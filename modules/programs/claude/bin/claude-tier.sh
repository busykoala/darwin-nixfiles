# claude-tier <hands-off|ask|ship>: set what Claude may push, merge and deploy
# in this repository. The tiers are defined here and nowhere else; run it
# without an argument to print them.
#
# Writes two untracked files at the main checkout's root:
#   CLAUDE.local.md              one line that tells Claude the tier
#   .claude/settings.local.json  the permission rules that enforce it
# Rules this script wrote for another tier are removed; all others are kept.
# A linked worktree outside the main checkout gets the rules but not the line:
# Claude Code reads CLAUDE.local.md only from the session's own directories.

declare -A meaning=(
  [ship]="Commit and push verified work, main included, without asking."
  [ask]="Commit only when I ask. Prepare the change, then ask before you push, merge or deploy."
  [hands-off]="Commit only when I ask. Never push, merge, deploy or apply here. Give me the exact commands and wait for my output."
)
# What "ask" prompts for and "hands-off" denies.
publish='["Bash(git push*)", "Bash(gh pr merge*)", "Bash(az repos pr update*)"]'
# What "ship" allows without a prompt. Force-pushes and infrastructure applies
# stay behind the ask rules in the user settings in every tier.
ship='["Bash(git add *)", "Bash(git commit *)", "Bash(git push)", "Bash(git push origin *)", "Bash(git push -u origin *)"]'

tier="${1:-}"
case "$tier" in
  ship) list=allow rules="$ship" ;;
  ask) list=ask rules="$publish" ;;
  hands-off) list=deny rules="$publish" ;;
  *)
    echo "usage: claude-tier <tier>" >&2
    for tier in hands-off ask ship; do
      echo "  $tier: ${meaning[$tier]}" >&2
    done
    exit 64
    ;;
esac

root="$(main_root "$PWD")"
settings="$root/.claude/settings.local.json"
instructions="$root/CLAUDE.local.md"

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT

mkdir -p "$root/.claude"
[[ -s "$settings" ]] || echo '{}' >"$settings"
jq --arg list "$list" --argjson rules "$rules" --argjson publish "$publish" --argjson ship "$ship" '
  .permissions.allow = ((.permissions.allow // []) - $ship)
  | .permissions.ask = ((.permissions.ask // []) - $publish)
  | .permissions.deny = ((.permissions.deny // []) - $publish)
  | .permissions[$list] += $rules
  | .permissions |= with_entries(select(.value != []))
' "$settings" >"$tmp"
cat "$tmp" >"$settings"

touch "$instructions"
{
  awk '!/^Authority tier: /' "$instructions"
  echo "Authority tier: $tier. ${meaning[$tier]}"
} >"$tmp"
cat "$tmp" >"$instructions"

echo "$tier: $instructions, $settings"

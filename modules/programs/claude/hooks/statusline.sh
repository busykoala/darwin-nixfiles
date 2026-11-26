# Claude Code status line: model · repo@branch* · context % · cost
# Input: statusline JSON on stdin (model.display_name, workspace.current_dir,
# context_window.used_percentage, cost.total_cost_usd).

input="$(cat)"
# Unit separator, not tab: `read` collapses runs of whitespace separators,
# which would shift fields when one is empty.
IFS=$'\x1f' read -r model dir ctx cost < <(
  jq -r '[
    (.model.display_name // "?"),
    (.workspace.current_dir // .cwd // ""),
    ((.context_window.used_percentage // 0) | floor | tostring),
    ((.cost.total_cost_usd // 0) * 100 | round / 100 | tostring)
  ] | join("\u001f")' <<<"$input"
)

dim=$'\e[2m'; reset=$'\e[0m'; yellow=$'\e[33m'; red=$'\e[31m'; green=$'\e[32m'

where="${dir/#"$HOME"/\~}"
if branch="$(git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null || git -C "$dir" rev-parse --short HEAD 2>/dev/null)"; then
  top="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)"
  dirty=""
  [[ -n "$(git -C "$dir" status --porcelain --untracked-files=no 2>/dev/null | head -1)" ]] && dirty="*"
  where="$(basename "$top")${dim}@${reset}${branch}${dirty}"
fi

ctx_color="$green"
((ctx >= 50)) && ctx_color="$yellow"
((ctx >= 80)) && ctx_color="$red"

printf '%s %s·%s %s %s·%s %sctx %s%%%s %s·%s $%s\n' \
  "$model" "$dim" "$reset" "$where" "$dim" "$reset" "$ctx_color" "$ctx" "$reset" "$dim" "$reset" "$cost"

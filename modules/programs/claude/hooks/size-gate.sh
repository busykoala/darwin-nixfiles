# Second step of the PostToolUse hook (see post-edit.sh), given the changed
# file as $1: stop oversized source files from growing. A file over the limit
# that is longer than at HEAD blocks (exit 2, stderr goes back to Claude). A
# file that is already too long can still be edited and shrunk; a new file may
# not start out over the limit.
#
# The limit is 400 lines unless the repository's .claude/size-gate (untracked,
# at the main checkout's root) says otherwise: first line a number or `off`,
# every further line one repo-relative path to exempt.

file="$1"
case "$file" in
  *.ts | *.tsx | *.js | *.jsx | *.mjs | *.cjs | *.py | *.go | *.rs | *.java | *.kt | *.cs | *.rb | *.php | *.swift | *.c | *.cc | *.cpp | *.h | *.hpp | *.scala | *.sql | *.tf | *.sh | *.lua | *.nix) ;;
  *) exit 0 ;;
esac

dir="${file%/*}"
name="${file##*/}"
root="$(main_root "$dir" 2>/dev/null)" || exit 0

limit=400
exempt=()
config="$root/.claude/size-gate"
if [[ -f "$config" ]]; then
  mapfile -t lines <"$config"
  if ((${#lines[@]})); then
    limit="${lines[0]}"
    exempt=("${lines[@]:1}")
  fi
fi

[[ "$limit" == "off" ]] && exit 0
if [[ ! "$limit" =~ ^[0-9]+$ ]]; then
  echo "size-gate: the first line of $config must be a number or 'off', got '$limit'" >&2
  exit 2
fi

now="$(wc -l <"$file")"
((now > limit)) || exit 0

relative="$(git -C "$dir" rev-parse --show-prefix)$name"
for path in "${exempt[@]}"; do
  [[ "$path" == "$relative" ]] && exit 0
done

# No HEAD version (new file, repository without commits) counts as 0 lines.
before="$({ git -C "$dir" show "HEAD:./$name" 2>/dev/null || true; } | wc -l)"
((now > before)) || exit 0

echo "$file is $now lines (limit $limit, $before at HEAD). Split it by responsibility into modules before continuing. Do not raise the limit." >&2
exit 2

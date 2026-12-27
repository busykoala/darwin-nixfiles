# PostToolUse hook (Edit|Write): format the file Claude just changed, then
# check its size. One hook entry runs both because separate PostToolUse hooks
# run in parallel, and the size check must see the formatted file.
#
# Contract: JSON on stdin (tool_input.file_path). Exit 0 = fine,
# exit 2 + stderr = Claude sees the message and fixes it.

input="$(</dev/stdin)"
file="$(jq -r '.tool_input.file_path // empty' <<<"$input")"
[[ -n "$file" && -f "$file" ]] || exit 0

claude-format-file "$file"
claude-size-gate "$file"

# PreToolUse hook (Bash): a long command needs a description, because that is
# the summary shown above the command in a permission prompt. Exit 2 blocks the
# call before any prompt appears; Claude reads stderr and retries with one.

jq -e '.tool_input | (.command | length) <= 100 or ((.description // "") | test("\\S"))' >/dev/null && exit 0

echo "Repeat this call with the description field set: one plain sentence saying what the command does and what it changes or deletes, if anything. The user reads it to decide on a permission prompt." >&2
exit 2

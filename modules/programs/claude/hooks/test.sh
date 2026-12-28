#!/usr/bin/env bash
# Behaviour tests for the Claude Code hooks and claude-tier. Run by the flake's
# claude-hooks check with the packaged scripts on PATH: each case feeds a hook
# the JSON it would get from Claude Code and asserts on its exit code or output.
# shellcheck disable=SC2016  # the commands under test are passed literally
set -euo pipefail

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
# Isolated from the machine: no user git config, no real cache directory.
export HOME="$work/home" XDG_CACHE_HOME="$work/cache"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
mkdir -p "$HOME"
bash="$(command -v bash)"
failures=0

fail() {
  echo "FAIL: $1" >&2
  failures=$((failures + 1))
}

# expect_exit <code> <case name> <command...>: stdin goes to the command.
expect_exit() {
  local want="$1" name="$2" got=0
  shift 2
  "$@" >/dev/null 2>&1 || got=$?
  [[ "$got" == "$want" ]] || fail "$name: exit $got, expected $want"
}

new_repo() {
  git init -q -b main "$1"
  git -C "$1" config user.name test
  git -C "$1" config user.email test@example.invalid
  # The untracked Claude files are globally ignored on a real machine.
  echo '.claude/' >>"$1/.git/info/exclude"
  mkdir -p "$1/.claude"
}

commit_all() {
  git -C "$1" add -A
  git -C "$1" commit -q -m "$2"
}

# --- size-gate ----------------------------------------------------------------
repo="$work/repo"
new_repo "$repo"
seq 1 300 >"$repo/small.py"
seq 1 450 >"$repo/legacy.py"
seq 1 450 >"$repo/exempt.py"
seq 1 1000 >"$repo/README.md"
commit_all "$repo" init

size() { expect_exit "$1" "size-gate: $2" claude-size-gate "$3"; }

size 0 "file under the limit" "$repo/small.py"
size 0 "legacy file, unchanged" "$repo/legacy.py"
echo more >>"$repo/legacy.py"
size 2 "legacy file grew" "$repo/legacy.py"
echo 1000 >"$repo/.claude/size-gate"
size 0 "repository raises the limit" "$repo/legacy.py"
echo off >"$repo/.claude/size-gate"
size 0 "repository switches the gate off" "$repo/legacy.py"
echo many >"$repo/.claude/size-gate"
size 2 "malformed limit fails loudly" "$repo/legacy.py"
printf '400\nexempt.py\n' >"$repo/.claude/size-gate"
echo more >>"$repo/exempt.py"
size 0 "exempt path" "$repo/exempt.py"
size 2 "exemption is per path" "$repo/legacy.py"
rm "$repo/.claude/size-gate"
seq 1 440 >"$repo/legacy.py"
size 0 "legacy file shrank but is still long" "$repo/legacy.py"
seq 1 401 >"$repo/new.py"
size 2 "new file over the limit" "$repo/new.py"
echo more >>"$repo/README.md"
size 0 "not a source file" "$repo/README.md"
mkdir "$work/plain"
seq 1 500 >"$work/plain/loose.py"
size 0 "file outside a repository" "$work/plain/loose.py"
git -C "$repo" worktree add -q "$work/repo-wt" -b wt
echo more >>"$work/repo-wt/legacy.py"
size 2 "linked worktree, default limit" "$work/repo-wt/legacy.py"
echo off >"$repo/.claude/size-gate"
size 0 "linked worktree reads the main checkout's config" "$work/repo-wt/legacy.py"

# --- post-edit ---------------------------------------------------------------
post() {
  expect_exit "$1" "post-edit: $2" claude-post-edit \
    <<<"$(jq -n --arg file "$3" '{tool_input: {file_path: $file}}')"
}

rm "$repo/.claude/size-gate"
post 0 "file under the limit" "$repo/small.py"
post 2 "file over the limit" "$repo/new.py"
post 0 "file that no longer exists" "$repo/gone.py"

# --- stop-check ---------------------------------------------------------------
stop="$work/stop"
new_repo "$stop"
echo start >"$stop/a.txt"
commit_all "$stop" init
: >"$work/runs"

runs() { wc -l <"$work/runs"; }
# The check records each run, then does what the case asks for.
write_check() {
  printf '#!%s\necho run >>%q\n%s\n' "$bash" "$work/runs" "$1" >"$stop/.claude/check"
  chmod +x "$stop/.claude/check"
}
stopping() { expect_exit "$1" "stop-check: $2" claude-stop-check <<<"$(jq -n --arg cwd "${3:-$stop}" '{cwd: $cwd}')"; }
ran_times() { (($(runs) == $1)) || fail "stop-check: $2 (check ran $(runs) times, expected $1)"; }

write_check "exit 0"
stopping 0 "clean tree"
ran_times 0 "clean tree runs nothing"
echo one >>"$stop/a.txt"
stopping 0 "passing check"
stopping 0 "same state again"
ran_times 1 "a state that passed is not re-checked"

write_check "exit 1"
echo two >>"$stop/a.txt"
stopping 2 "failing check blocks"
stopping 0 "a state that failed blocks only once"
echo three >>"$stop/a.txt"
stopping 2 "a new change is checked again"

write_check "echo generated >>generated.txt"
echo four >>"$stop/a.txt"
stopping 0 "check that writes into the tree"
stopping 0 "the state the check left behind"
ran_times 4 "a check that writes files does not loop"

echo five >>"$stop/a.txt"
CLAUDE_RELATED_TESTS=0 stopping 0 "opted out"
ran_times 4 "opt-out runs nothing"

git -C "$stop" worktree add -q "$work/stop-wt" -b wt
echo six >>"$work/stop-wt/a.txt"
write_check "exit 1"
stopping 2 "linked worktree runs the main checkout's check" "$work/stop-wt"

git -C "$stop" add -f .claude/check
commit_all "$stop" "track the check"
echo seven >>"$stop/a.txt"
before="$(runs)"
stopping 0 "tracked check"
ran_times "$before" "a check that git tracks is never run"

# --- rm-guard -----------------------------------------------------------------
project="$work/project"
mkdir -p "$project/temp/real"
ln -s /usr "$project/temp/link"

# decision_case <want> <label> <command> <cwd> <hook...>
decision_case() {
  local want="$1" label="$2" command="$3" cwd="$4" got
  shift 4
  got="$(jq -n --arg command "$command" --arg cwd "$cwd" \
    '{tool_input: {command: $command}, cwd: $cwd}' | "$@" |
    jq -r '.hookSpecificOutput.permissionDecision')"
  [[ "${got:-none}" == "$want" ]] || fail "$label: '$command' gave ${got:-none}, expected $want"
}

# rm_case <allow|ask|none> <command> [cwd]
rm_case() { decision_case "$1" rm-guard "$2" "${3:-$project}" claude-rm-guard; }

rm_case allow 'rm -rf .pytest_cache'
rm_case allow 'rm -rf .pytest_cache .ruff_cache'
rm_case allow 'rm -fr __pycache__'
rm_case allow 'rm -r -f src/.mypy_cache'
rm_case allow 'rm -rf .pytest_cache && rm -rf .hypothesis'
rm_case allow 'rm -rf /tmp/claude-rm-guard-test/build'
rm_case allow 'rm -rf temp/real'
rm_case allow "rm -rf $project/tmp/out"
rm_case allow 'find . -name __pycache__ -type d -prune -exec rm -rf {} +'
rm_case allow "find . -name '__pycache__' -exec rm -rf {} \\;"

rm_case none 'ls -la'
rm_case none 'rm notes.txt'
rm_case none 'git commit -m "rm old files"'
rm_case none 'git rm --cached notes.txt'
rm_case none 'echo done && rm -rf .pytest_cache'
rm_case none 'cd sub && rm -rf __pycache__'

rm_case ask 'rm -rf src'
rm_case ask 'rm -rf /Users/nobody/project'
rm_case ask 'rm -rf /'
rm_case ask 'rm -rf /tmp'
rm_case ask 'rm -rf temp'
rm_case ask 'rm -rf ..'
rm_case ask 'rm -rf *'
rm_case ask 'rm -rf ~/x'
rm_case ask 'rm -rf "$HOME"'
rm_case ask 'rm -v -rf src'
rm_case ask 'rm src -rf'
rm_case ask 'rm --recursive --force src'
rm_case ask 'sudo rm -rf .pytest_cache'
rm_case ask '/bin/rm -rf .pytest_cache'
rm_case ask "bash -c 'rm -rf /Users/nobody/x'"
rm_case ask "rm -rf 'unbalanced"
rm_case ask 'find . -name "*.py" -exec rm -rf {} +'
# Claude's own files and regenerable directories, however they are written.
own=/private/tmp/claude-501/session/scratchpad
rm_case allow "S=$own; T=\$S/a7; rm -rf \$T/base"
rm_case none "S=$own; T=\$S/a7;"$'\n'"W=/Users/nobody/p; cd \$W; rm -rf \$T/base; mkdir -p \$T/base"
rm_case allow "T=\"$own/a7\" && rm -rf \"\${T}/base\""
rm_case allow "rm -f $own/shots/*.png"
rm_case allow "cd $own && rm -rf out"
rm_case allow 'rm -rf out' "$own"
rm_case allow 'rm -rf node_modules .next .venv'
rm_case allow 'rm -rf .pytest_cache/v'
rm_case ask 'T=/Users/nobody/x; rm -rf $T/y'
rm_case ask 'T=; rm -rf $T/y'
rm_case ask 'rm -rf $T/y'
rm_case ask 'T=/tmp/x; T=/Users/nobody; rm -rf $T/y'
rm_case ask 'T=/tmp/x; export T=/Users/nobody; rm -rf $T/y'
rm_case ask 'T=/tmp/x; T+=/../../Users; rm -rf $T/y'
rm_case ask 'T=/tmp/x; read T; rm -rf $T/y'
rm_case ask 'T=/tmp/x; for T in /Users/*; do rm -rf $T/y; done'
rm_case ask 'false && T=/tmp/x; rm -rf $T/y'
rm_case ask 'T=/tmp/x | rm -rf $T/y'
rm_case ask 'T=/tmp/x & rm -rf $T/y'
rm_case ask 'T=/tmp/x rm -rf $T/y'
rm_case ask 'T=$(pwd); rm -rf $T/y'
rm_case ask 'T=/tmp/x; rm -rf $T/../../Users/nobody'
rm_case ask 'T=/tmp/x; rm -rf $T /Users/nobody/y'
rm_case ask 'T=/tmp/x; rm -rf $Tother/y'
rm_case ask 'rm -rf /tmp/*'
rm_case ask 'rm -rf /tmp/x/*/y'
rm_case ask 'rm -rf /tmp/x/*/'
rm_case ask 'rm -rf "/tmp/x" "/Users/nobody/y"'
rm_case ask 'cd /tmp/x; rm -rf src'
rm_case ask 'cd /tmp/x && ls; rm -rf src'
rm_case ask 'cd /tmp/x || rm -rf src'
rm_case ask 'cd /tmp/x && cd /Users/nobody && rm -rf src'
rm_case ask 'cd /tmp/x && rm -rf ../../Users/nobody'
rm_case ask 'rm -rf build dist data .git .env'
rm_case ask 'rm -rf src' /Users/nobody/.cache/project
rm_case ask 'rm -rf /private/tmp/claude-501'
rm_case ask 'rm -rf /private/tmp/claude-501/*'
rm_case ask $'rm \\\n  -rf src'
rm_case ask 'rm -rf /Users/nobody/.venv/project/src' /Users/nobody/.venv/project
rm_case ask 'git clone u /tmp/x || cd /tmp/x && rm -rf .git'
rm_case ask 'echo x | cd /tmp/x && rm -rf src'
rm_case ask 'T=/tmp/x; source .env; rm -rf $T/y'
rm_case ask 'T=/tmp/x; . ./env.sh; rm -rf $T/y'
rm_case ask 'T=/tmp/x/y; rm -rf $T:h:h:h'
rm_case ask 'IFS=/; T=/tmp/src; rm -rf $T/y'
rm_case ask "rm -rf $HOME/.cache"
rm_case ask 'rm -rf /opt/homebrew/lib/node_modules'
rm_case ask 'find /opt -name node_modules -exec rm -rf {} +'
rm_case allow "rm -rf $HOME/other/node_modules"
rm_case allow "find $HOME/other -name __pycache__ -exec rm -rf {} +"
rm_case none 'T=/tmp/x; find . -name a; rm -rf $T/y'
# Inputs the original guard let through silently.
rm_case ask 'rm -rf /tmp/a#b /Users/nobody/x'
rm_case ask "rm -rf /tmp/x ';' /Users/nobody/x"
rm_case ask 'rm -rf /tmp/x \; /Users/nobody/x'
rm_case ask "SP='/tmp/x /Users/nobody/x'; rm -rf \$SP"
rm_case ask 'rm -rf temp/link/'
rm_case ask 'rm -rf temp/link/share'
rm_case ask 'builtin cd /elsewhere && rm -rf temp/x'
rm_case ask '{ cd /elsewhere; }; rm -rf temp/x'
rm_case ask 'cd sub && rm -rf __pycache__/'
rm_case ask 'rm -rf src' /private/tmp/some-worktree

reason="$(jq -n --arg cwd "$project" '{tool_input: {command: "T=/x; cd $T; rm -rf $T/base; ls | wc -l"}, cwd: $cwd}' |
  claude-rm-guard | jq -r '.hookSpecificOutput.permissionDecisionReason')"
[[ "$reason" == "Deletes files: rm -rf \$T/base"$'\n'* ]] || fail "rm-guard: the prompt names the rm statement, got: $reason"

# --- require-summary ----------------------------------------------------------
# summary <exit code> <case name> <command> [description]
summary() {
  expect_exit "$1" "require-summary: $2" claude-require-summary \
    <<<"$(jq -n --arg command "$3" --arg description "${4:-}" '{tool_input: {$command, $description}}')"
}
long="$(printf 'echo %0100d' 1)"
summary 0 "short command without a description" "git status"
summary 2 "long command without a description" "$long"
summary 2 "long command with a blank description" "$long" "  "
summary 0 "long command with a description" "$long" "Print a number"
expect_exit 2 "require-summary: description field missing" claude-require-summary \
  <<<"$(jq -n --arg command "$long" '{tool_input: {$command}}')"

# --- claude-tier --------------------------------------------------------------
tiered="$work/tiered"
new_repo "$tiered"
echo x >"$tiered/x"
commit_all "$tiered" init
rules="$tiered/.claude/settings.local.json"
notes="$tiered/CLAUDE.local.md"
echo '{"permissions": {"allow": ["Bash(make *)"]}}' >"$rules"
echo 'My own note.' >"$notes"
has() { jq -e --arg rule "$2" ".permissions.$1 // [] | index(\$rule)" "$rules"; }
lacks() { ! has "$@"; }

(cd "$tiered" && claude-tier ship >/dev/null)
expect_exit 0 "tier: ship allows a push" has allow 'Bash(git push)'
expect_exit 0 "tier: ship keeps rules it does not own" has allow 'Bash(make *)'
expect_exit 0 "tier: ship names the tier" grep -q '^Authority tier: ship\.' "$notes"
expect_exit 0 "tier: the note outside the block survives" grep -qx 'My own note.' "$notes"

(cd "$tiered" && claude-tier hands-off >/dev/null)
expect_exit 0 "tier: hands-off denies a push" has deny 'Bash(git push*)'
expect_exit 0 "tier: hands-off removes the ship rules" lacks allow 'Bash(git push)'
expect_exit 0 "tier: still keeps rules it does not own" has allow 'Bash(make *)'
expect_exit 0 "tier: one tier line only" test "$(grep -c '^Authority tier:' "$notes")" = 1
expect_exit 0 "tier: hands-off names the tier" grep -q '^Authority tier: hands-off\.' "$notes"

git -C "$tiered" worktree add -q "$work/tiered-wt" -b wt
(cd "$work/tiered-wt" && claude-tier ask >/dev/null)
expect_exit 0 "tier: a linked worktree sets the main checkout's tier" has ask 'Bash(git push*)'
expect_exit 0 "tier: ask removes the deny rules" lacks deny 'Bash(git push*)'
expect_exit 0 "tier: nothing is written into the worktree" test ! -e "$work/tiered-wt/CLAUDE.local.md"

expect_exit 64 "tier: unknown tier" claude-tier bogus
expect_exit 128 "tier: outside a repository" env -C "$work/plain" claude-tier ask

# --- pentest-scope ------------------------------------------------------------
export XDG_STATE_HOME="$work/state"

# scope_case <deny|ask|none> <command>
scope_case() { decision_case "$1" pentest-scope "$2" "$work" pentest-scope guard; }

# No scope: attack tools reach only this machine, scanners are not its business.
scope_case deny 'sqlmap -u https://app.example.ch/?id=1 --batch'
scope_case none 'sqlmap -u http://localhost:3000/?id=1 --batch'
scope_case none 'ffuf -u http://127.0.0.1:8000/FUZZ -w words.txt'
scope_case none 'nmap -sV app.example.ch'
scope_case none 'sqlmap -hh'
scope_case none 'rg sqlmap README.md'
scope_case none 'command -v sqlmap'
scope_case none 'nix build nixpkgs#sqlmap'
scope_case none 'git commit -m "Add sqlmap and ffuf"'
scope_case none $'cat > notes.md <<\'E\'\nsqlmap isn\'t run here\nffuf -u https://other.example/\nE\nls'

expect_exit 2 "pentest-scope: a whole network is refused" pentest-scope open 10.0.0.0/8
expect_exit 2 "pentest-scope: a top-level wildcard is refused" pentest-scope open '*.ch'
expect_exit 2 "pentest-scope: a word is refused" pentest-scope open production
expect_exit 2 "pentest-scope: a scope has to end" pentest-scope open a.example.ch --hours 1000
expect_exit 0 "pentest-scope: open" pentest-scope open https://app.example.ch/login \
  '*.lab.example.ch' 192.0.2.0/28 --exclude mail.lab.example.ch --exclude 192.0.2.5

scope_case none 'sqlmap -u "https://app.example.ch/?id=1&b=2" --batch -H "X: $TOKEN"'
scope_case none 'sqlmap -u https://app.example.ch/ --data "url=http://169.254.169.254/"'
scope_case none 'ffuf -u https://app.example.ch/FUZZ -w words.txt -o out.json 2>&1 | tail -5'
scope_case none 'ffuf -u https://FUZZ.lab.example.ch/ -w words.txt'
scope_case none 'uvx schemathesis run https://app.example.ch/openapi.json --rate-limit 5/s'
scope_case none 'nmap -sV -p 22,443 192.0.2.7 app.example.ch'
scope_case none 'nuclei -u https://app.example.ch -t http/cves/ -rl 20'
scope_case none 'curl https://docs.example.org/'

scope_case deny 'sqlmap -u https://example.ch/?id=1'
scope_case deny 'sqlmap --url=https://evil.example/?id=1'
scope_case deny 'sqlmap -u https://app.example.ch@evil.example/'
scope_case deny 'sqlmap -u https://app.example.ch.evil.example/'
scope_case deny 'ffuf -u https://mail.lab.example.ch/FUZZ -w words.txt'
scope_case deny 'nmap 192.0.2.5'
scope_case deny 'nmap 192.0.2.0/28'
scope_case deny 'nmap 192.0.2.0/24'
scope_case deny 'nmap 192.0.2.1-200'
scope_case deny 'nmap app.example.ch other.example'
scope_case deny 'nmap -iL hosts.txt'
scope_case deny 'nmap $HOSTS'
scope_case deny 'naabu -host app.example.ch,other.example'
scope_case deny 'nuclei -l hosts.txt'
scope_case deny 'sqlmap -r request.txt'
scope_case deny 'sqlmap -u "$URL"'
scope_case deny 'katana -u https://app.example.ch -ns'
scope_case deny 'cat hosts | xargs -n1 sqlmap -u'
scope_case deny 'for h in a b; do ffuf -u https://$h/FUZZ -w words.txt; done'
scope_case deny "bash -c 'sqlmap -u https://other.example/'"
scope_case deny "timeout 60 sh -c 'sqlmap -u https://other.example/'"
scope_case deny "if true; then sudo bash -c 'sqlmap -u https://other.example/'; fi"
scope_case deny 'ssh app.example.ch nmap other.example'
scope_case deny 'feroxbuster --stdin -u https://app.example.ch'
scope_case deny 'hydra -M hosts.txt app.example.ch ssh'
scope_case none 'sqlmap -v 1 -u https://app.example.ch/ --batch'
scope_case deny 'echo "$(sqlmap -u https://other.example/)"'
scope_case deny 'cd /tmp && TOKEN=x sudo -E sqlmap -u https://other.example/'
scope_case deny 'nix run nixpkgs#wapiti -- -u https://other.example/'
scope_case ask "sqlmap -u 'https://app.example.ch"
expect_exit 0 "pentest-scope: allowed calls are logged" grep -q $'\tnmap\t192.0.2.7 app.example.ch$' \
  "$XDG_STATE_HOME/pentest/log.tsv"
expect_exit 1 "pentest-scope: denied calls are not" grep -q evil "$XDG_STATE_HOME/pentest/log.tsv"

jq '.until = 0' "$XDG_STATE_HOME/pentest/scope.json" >"$work/expired.json"
cp "$work/expired.json" "$XDG_STATE_HOME/pentest/scope.json"
scope_case deny 'sqlmap -u https://app.example.ch/'
pentest-scope open app.example.ch >/dev/null
pentest-scope close >/dev/null
scope_case deny 'sqlmap -u https://app.example.ch/'

if ((failures)); then
  echo "$failures hook test(s) failed" >&2
  exit 1
fi
echo "hook tests passed"

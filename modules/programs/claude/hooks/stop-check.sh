# Stop hook: before Claude finishes a turn, run the project's checks on the
# changed working tree. On failure, block the stop (exit 2) and hand the
# failing output back so Claude fixes it before reporting "done".
#
# What runs:
#   .claude/check at the main checkout's root, if it is executable and not
#     tracked by git (a cloned repository must not be able to ship one).
#   Otherwise only the tests related to the changed files:
#     Python (pyproject.toml): pytest --testmon if pytest-testmon is installed,
#       else the test files that match changed modules (test_<name>.py /
#       <name>_test.py) plus changed test files. No match -> nothing runs.
#     JS/TS (package.json): vitest related --run / jest --findRelatedTests.
#
# Opt out per shell: CLAUDE_RELATED_TESTS=0
# Results are cached per working-tree state: a state that passed is never
# re-checked, and a state that failed blocks only once, so Claude can stop
# after explaining a failure it cannot fix. Work that is already committed is
# not checked.

input="$(cat)"

[[ "${CLAUDE_RELATED_TESTS:-1}" == "0" ]] && exit 0

cwd="$(jq -r '.cwd // empty' <<<"$input")"
cd "${cwd:-$PWD}" 2>/dev/null || exit 0
root="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
cd "$root" || exit 0

changed_files() {
  {
    git diff --name-only HEAD 2>/dev/null
    git ls-files --others --exclude-standard 2>/dev/null
  } | sort -u | while IFS= read -r f; do
    case "$f" in
      */__pycache__/* | __pycache__/* | .pytest_cache/* | */node_modules/* | node_modules/* | .venv/* | *.pyc) continue ;;
    esac
    [[ -f "$f" ]] && printf '%s\n' "$f"
  done
}

# Hash of the repository path, the diff against HEAD and the given files.
tree_state() {
  {
    printf '%s\n' "$root"
    git diff HEAD 2>/dev/null || true
    printf '%s\0' "$@" | xargs -0 cat 2>/dev/null || true
  } | sha256sum | cut -c1-32
}

mapfile -t changed < <(changed_files)
((${#changed[@]})) || exit 0

cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/claude-related-tests"
mkdir -p "$cache_dir"
state="$(tree_state "${changed[@]}")"
[[ -e "$cache_dir/$state" || -e "$cache_dir/$state.reported" ]] && exit 0

log="$(mktemp)"
trap 'rm -f "$log"' EXIT
ran=0
status=0

run() {
  ran=1
  printf '%s %s\n' "\$" "$*" >>"$log"
  timeout "${CLAUDE_RELATED_TESTS_TIMEOUT:-180}" "$@" >>"$log" 2>&1 || status=$?
}

related_python_tests() {
  local py_changed=() pytest=(pytest) python=(python3) tests=() f base t
  for f in "${changed[@]}"; do [[ "$f" == *.py ]] && py_changed+=("$f"); done
  ((${#py_changed[@]})) || return 0
  [[ -f pyproject.toml ]] || return 0
  if [[ -f uv.lock ]]; then
    pytest=(uv run --quiet pytest)
    python=(uv run --quiet python)
  fi
  # Project has no pytest installed: nothing to run.
  "${python[@]}" -c 'import pytest' >/dev/null 2>&1 || return 0
  if "${python[@]}" -c 'import testmon' >/dev/null 2>&1; then
    run "${pytest[@]}" --testmon -q -x
    return 0
  fi
  for f in "${py_changed[@]}"; do
    base="$(basename "$f" .py)"
    if [[ "$base" == test_* || "$base" == *_test || "$f" == tests/* ]]; then
      [[ "$base" == conftest ]] || tests+=("$f")
      continue
    fi
    [[ "$base" == __init__ ]] && continue
    while IFS= read -r t; do tests+=("$t"); done < <(
      git ls-files -- "*test_${base}.py" "*${base}_test.py"
    )
  done
  ((${#tests[@]})) || return 0
  mapfile -t tests < <(printf '%s\n' "${tests[@]}" | sort -u)
  run "${pytest[@]}" -q -x "${tests[@]}"
}

related_js_tests() {
  local js_changed=() f
  for f in "${changed[@]}"; do
    case "$f" in *.ts | *.tsx | *.js | *.jsx | *.mts | *.mjs) js_changed+=("$f") ;; esac
  done
  ((${#js_changed[@]})) || return 0
  [[ -f package.json ]] || return 0
  if [[ -x node_modules/.bin/vitest ]]; then
    run node_modules/.bin/vitest related --run --passWithNoTests "${js_changed[@]}"
  elif [[ -x node_modules/.bin/jest ]]; then
    run node_modules/.bin/jest --findRelatedTests --passWithNoTests "${js_changed[@]}"
  fi
}

main="$(main_root "$root")"
if [[ -x "$main/.claude/check" ]] && ! git -C "$main" ls-files --error-unmatch .claude/check >/dev/null 2>&1; then
  run "$main/.claude/check"
else
  related_python_tests
  related_js_tests
fi

((ran)) || exit 0

# A check may write files itself (.coverage, .testmondata). Mark the state it
# left behind as well, or the next stop would see a new state and run again.
mapfile -t changed < <(changed_files)
after="$(tree_state "${changed[@]}")"

if ((status == 0)); then
  touch "$cache_dir/$state" "$cache_dir/$after"
  exit 0
fi

touch "$cache_dir/$state.reported" "$cache_dir/$after.reported"
{
  if ((status == 124)); then
    echo "The project's checks timed out (CLAUDE_RELATED_TESTS_TIMEOUT=${CLAUDE_RELATED_TESTS_TIMEOUT:-180}s)."
  else
    echo "The project's checks failed on the working tree. Fix what your changes broke before finishing. If a failure was there before your changes, say so and leave it alone."
  fi
  tail -n 80 "$log"
} >&2
exit 2

# Stop hook: before Claude finishes a turn, run only the tests related to the
# files changed in the working tree. On failure, block the stop (exit 2) and
# hand the failing output back so Claude fixes it before reporting "done".
#
# Selection:
#   Python (pyproject.toml): pytest --testmon if pytest-testmon is installed,
#     else the test files that match changed modules (test_<name>.py /
#     <name>_test.py) plus changed test files. No match -> nothing runs.
#   JS/TS (package.json): vitest related --run / jest --findRelatedTests.
#
# Opt out per repo: touch .claude/no-related-tests
# Opt out per shell: CLAUDE_RELATED_TESTS=0
# Results are cached per working-tree state, so an unchanged tree is never
# re-tested on the next stop.

input="$(cat)"

# Second pass after we already blocked once: let Claude stop.
[[ "$(jq -r '.stop_hook_active // false' <<<"$input")" == "true" ]] && exit 0
[[ "${CLAUDE_RELATED_TESTS:-1}" == "0" ]] && exit 0

cwd="$(jq -r '.cwd // empty' <<<"$input")"
root="${CLAUDE_PROJECT_DIR:-${cwd:-$PWD}}"
cd "$root" 2>/dev/null || exit 0
root="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
cd "$root" || exit 0
[[ -e .claude/no-related-tests ]] && exit 0

mapfile -t changed < <(
  {
    git diff --name-only HEAD 2>/dev/null
    git ls-files --others --exclude-standard 2>/dev/null
  } | sort -u | while IFS= read -r f; do
    case "$f" in
      */__pycache__/* | __pycache__/* | .pytest_cache/* | */node_modules/* | node_modules/* | .venv/* | *.pyc) continue ;;
    esac
    [[ -f "$f" ]] && printf '%s\n' "$f"
  done
)
((${#changed[@]})) || exit 0

# Skip when this exact tree state already passed, or already failed once and
# was reported (no endless block loop even without stop_hook_active).
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/claude-related-tests"
mkdir -p "$cache_dir"
state="$( { git diff HEAD || true; printf '%s\0' "${changed[@]}" | xargs -0 cat 2>/dev/null || true; } | sha256sum | cut -c1-32)"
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

# --- Python -------------------------------------------------------------------
py_changed=()
for f in "${changed[@]}"; do [[ "$f" == *.py ]] && py_changed+=("$f"); done
if ((${#py_changed[@]})) && [[ -f pyproject.toml ]]; then
  pytest=(pytest)
  python=(python3)
  if [[ -f uv.lock ]]; then
    pytest=(uv run --quiet pytest)
    python=(uv run --quiet python)
  fi
  if ! "${python[@]}" -c 'import pytest' >/dev/null 2>&1; then
    : # project has no pytest installed; nothing to run
  elif "${python[@]}" -c 'import testmon' >/dev/null 2>&1; then
    run "${pytest[@]}" --testmon -q -x
  else
    tests=()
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
    if ((${#tests[@]})); then
      mapfile -t tests < <(printf '%s\n' "${tests[@]}" | sort -u)
      run "${pytest[@]}" -q -x "${tests[@]}"
    fi
  fi
fi

# --- JS / TS ------------------------------------------------------------------
js_changed=()
for f in "${changed[@]}"; do
  case "$f" in *.ts | *.tsx | *.js | *.jsx | *.mts | *.mjs) js_changed+=("$f") ;; esac
done
if ((${#js_changed[@]})) && [[ -f package.json ]]; then
  if [[ -x node_modules/.bin/vitest ]]; then
    run node_modules/.bin/vitest related --run --passWithNoTests "${js_changed[@]}"
  elif [[ -x node_modules/.bin/jest ]]; then
    run node_modules/.bin/jest --findRelatedTests --passWithNoTests "${js_changed[@]}"
  fi
fi

((ran)) || exit 0

if ((status == 0)); then
  touch "$cache_dir/$state"
  exit 0
fi

touch "$cache_dir/$state.reported"
{
  if ((status == 124)); then
    echo "Related tests timed out (CLAUDE_RELATED_TESTS_TIMEOUT=${CLAUDE_RELATED_TESTS_TIMEOUT:-180}s)."
  else
    echo "Tests related to your changes failed. Fix them before finishing (or explain why they are expected to fail):"
  fi
  tail -n 80 "$log"
} >&2
exit 2

# PostToolUse hook (Edit|Write): format the file Claude just changed with the
# project's own tooling, and hand remaining lint errors back to Claude.
#
# Contract: JSON on stdin (tool_input.file_path, cwd). Exit 0 = fine,
# exit 2 + stderr = Claude sees the message and fixes it.
# Formatters run only when the project already uses them, so repos without a
# formatter config are never reformatted behind your back.

input="$(cat)"
file="$(jq -r '.tool_input.file_path // empty' <<<"$input")"
[[ -n "$file" && -f "$file" ]] || exit 0

dir="$(dirname "$file")"

# Walk up from the file to the first directory containing one of the markers.
find_up() {
  local d="$dir" marker
  while [[ "$d" != "/" ]]; do
    for marker in "$@"; do
      [[ -e "$d/$marker" ]] && { printf '%s\n' "$d"; return 0; }
    done
    d="$(dirname "$d")"
  done
  return 1
}

fail() {
  printf '%s\n' "$1" >&2
  exit 2
}

case "$file" in
  *.py | *.pyi)
    root="$(find_up pyproject.toml ruff.toml .ruff.toml)" || exit 0
    if grep -qs '\[tool.ruff' "$root/pyproject.toml" || [[ -e "$root/ruff.toml" || -e "$root/.ruff.toml" ]]; then
      # Prefer the project's pinned ruff so formatting matches CI.
      ruff=ruff
      [[ -x "$root/.venv/bin/ruff" ]] && ruff="$root/.venv/bin/ruff"
      (cd "$root" && "$ruff" format --quiet "$file") || true
      out="$(cd "$root" && "$ruff" check --fix --quiet "$file" 2>&1)" \
        || fail "ruff found issues in $file:"$'\n'"$out"
    fi
    ;;
  *.ts | *.tsx | *.js | *.jsx | *.mjs | *.cjs | *.css | *.scss | *.json | *.md | *.mdx)
    root="$(find_up package.json)" || exit 0
    if [[ -x "$root/node_modules/.bin/prettier" ]]; then
      (cd "$root" && node_modules/.bin/prettier --write --log-level warn "$file") || true
    fi
    case "$file" in
      *.ts | *.tsx | *.js | *.jsx | *.mjs | *.cjs)
        if [[ -x "$root/node_modules/.bin/eslint" ]]; then
          out="$(cd "$root" && timeout 60 node_modules/.bin/eslint --fix "$file" 2>&1)" \
            || fail "eslint found issues in $file:"$'\n'"$out"
        fi
        ;;
    esac
    ;;
  *.tf | *.tfvars)
    tofu fmt "$file" >/dev/null 2>&1 || true
    ;;
  *.nix)
    nixpkgs-fmt "$file" >/dev/null 2>&1 || true
    ;;
  *.sh | *.bash)
    out="$(shellcheck -S warning "$file" 2>&1)" \
      || fail "shellcheck found issues in $file:"$'\n'"$out"
    ;;
  *)
    # Extensionless scripts with a bash/sh shebang.
    if head -c 64 "$file" | grep -qE '^#!.*\b(ba)?sh\b'; then
      out="$(shellcheck -S warning "$file" 2>&1)" \
        || fail "shellcheck found issues in $file:"$'\n'"$out"
    fi
    ;;
esac

exit 0

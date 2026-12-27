# Prepended to the scripts that use a repository's untracked Claude files
# (.claude/check, .claude/size-gate, .claude/settings.local.json).

# Root of the main checkout of the repository containing directory $1. A linked
# worktree has no untracked files of its own, so they live here.
main_root() {
  local common
  common="$(git -C "$1" rev-parse --path-format=absolute --git-common-dir)" || return
  if [[ "${common##*/}" == ".git" ]]; then
    printf '%s\n' "${common%/*}"
  else
    # Bare repository or submodule: the common dir is not <root>/.git.
    git -C "$1" rev-parse --show-toplevel
  fi
}

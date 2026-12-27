"""PreToolUse guard for Bash: a recursive or forced rm of regenerable caches,
of anything in a temporary folder or of anything in the project's own scratch
folder runs without a prompt; any other recursive or forced rm asks.

Decisions (no permission rule for rm is needed or wanted beside this hook):
  allow  the command is nothing but such rm statements
  ask    it holds a recursive or forced rm this script cannot prove harmless
  none   anything else, including a harmless rm inside a longer command, which
         then takes the normal permission path

An rm is harmless when it is the statement's first word, carries only -r/-R/
-f/-v flags and names only: cache directories (CACHE_DIRS, by final path
component), paths written as absolute below a temporary folder (TEMP_ROOTS),
or paths below the session directory's scratch folders (SCRATCH_DIRS, e.g.
<project>/temp/x). Paths are resolved through symlinks first. A path with a
glob, variable, quote, backslash, ~ or .. is never harmless, and after a
cd/pushd/popd a relative path is no longer trusted. It fails closed: the hook
entry sets onFailure "block".
"""

import json
import os
import re
import shlex
import sys

CACHE_DIRS = frozenset(
    {
        ".ruff_cache",
        "__pycache__",
        ".pytest_cache",
        ".mypy_cache",
        ".hypothesis",
    }
)
# Scratch: nothing is kept there. Resolved, because /tmp is a symlink on macOS.
TEMP_ROOTS = tuple(os.path.realpath(root) for root in ("/tmp", "/var/folders"))
# A project's own scratch folders (e.g. oiz-remote/temp, gitignored).
SCRATCH_DIRS = ("temp", "tmp")
DIRECTORY_CHANGES = frozenset({"cd", "pushd", "popd"})
PUNCTUATION = ";&|()"
PLAIN_FLAGS = re.compile(r"-[rRfv]+")
# A flag that makes rm recursive or forced: any option with r, R or f in it.
RISKY_FLAG = re.compile(r"--?[a-zA-Z-]*[rRf][a-zA-Z-]*")
# An rm word followed, before the next separator, by such a flag. Counted on
# the raw text, so an rm inside quotes or a substitution counts too.
RISKY_RM = re.compile(r"(?<![\w.-])rm(?![\w.-])[^;&|\n]*?\s--?[a-zA-Z-]*[rRf]")
UNSAFE = re.compile(r"""[*?\[\]$`~{}'"\\]""")
FIND_PLAIN = frozenset({"-type", "-maxdepth", "-mindepth"})  # take one value
FIND_FLAGS = frozenset({"-prune", "-depth"})
HARMLESS = (
    f"a cache directory ({', '.join(sorted(CACHE_DIRS))}), a path in a temporary folder "
    f"or a path in the project's {'/ or '.join(SCRATCH_DIRS)}/"
)
REASONS = {
    "allow": f"rm of nothing but {HARMLESS}",
    "ask": f"rm -r/-f of something other than {HARMLESS}",
}


def below(path: str, root: str) -> bool:
    """Strictly below root, never root itself."""
    return path.startswith(root + "/")


def is_literal(path: str) -> bool:
    """Names exactly what it says: no glob, variable, quote, backslash, ~ or .."""
    return UNSAFE.search(path) is None and ".." not in path.split("/")


def only_plain_flags(flags: list[str]) -> bool:
    return all(PLAIN_FLAGS.fullmatch(flag) for flag in flags)


def is_disposable(path: str, cwd: str, *, relative_trusted: bool) -> bool:
    parts = [part for part in path.split("/") if part]
    if not parts or not is_literal(path):
        return False
    absolute = path.startswith("/")
    if not absolute and not relative_trusted:
        # Unknown directory (after a cd): a cache directory by name only, and
        # without the trailing slash that makes rm follow a symlink.
        return parts[-1] in CACHE_DIRS and not path.endswith("/")
    full = (path if absolute else os.path.join(cwd, path)).rstrip("/")
    if os.path.islink(full):
        return False
    real = os.path.realpath(full)
    if os.path.basename(real) in CACHE_DIRS:
        return True
    # Only a path written as absolute: a session may itself run below /tmp.
    if absolute and any(below(real, root) for root in TEMP_ROOTS):
        return True
    scratch = (os.path.join(os.path.realpath(cwd), name) for name in SCRATCH_DIRS)
    return any(below(real, root) for root in scratch)


def find_deletes_only_caches(words: list[str]) -> bool | None:
    """For ``find <paths> -name <cache dir> [-type d] [-prune] -exec rm -rf
    {} +|;``: True when it can only delete cache directories, False when it
    runs rm on anything else, None when it runs no rm at all."""
    if "-exec" not in words:
        return None
    exec_at = words.index("-exec")
    command = words[exec_at + 1 :]
    if not command or command[0] != "rm":
        return None
    # A trailing "\" is what is left of "\;": the ";" already ended the statement.
    rm_words = [w for w in command[1:] if w not in ("{}", "+", "\\")]
    if not only_plain_flags(rm_words) or "{}" not in command:
        return False
    index, names = 1, []
    while index < exec_at and not words[index].startswith(("-", "!")):
        if not is_literal(words[index]):
            return False
        index += 1
    while index < exec_at:
        word = words[index]
        if word in ("-name", "-iname") and index + 1 < exec_at:
            names.append(words[index + 1].strip("'\""))
            index += 2
        elif word in FIND_PLAIN and index + 1 < exec_at:
            index += 2
        elif word in FIND_FLAGS:
            index += 1
        else:
            return False  # -o, !, -path, -regex, ... could widen the match
    return len(names) == 1 and names[0] in CACHE_DIRS


def statements(command: str) -> list[list[str]]:
    """The command split into statements of words. Quotes and backslashes stay
    in the words (non-POSIX mode), so a quoted or escaped separator is part of
    a word that UNSAFE rejects, never a separator; nothing is a comment."""
    lexer = shlex.shlex(command.replace("\n", " ; "), posix=False, punctuation_chars=PUNCTUATION)
    lexer.whitespace_split = True
    lexer.commenters = ""
    result: list[list[str]] = [[]]
    for token in lexer:
        if all(char in PUNCTUATION for char in token):
            result.append([])
        else:
            result[-1].append(token)
    return [words for words in result if words]


def harmless_rms(stmts: list[list[str]], cwd: str) -> int | None:
    """How many of the statements are a harmless recursive or forced rm, or
    None if one of them is such an rm and not harmless."""
    count = 0
    relative_trusted = True
    for words in stmts:
        if any(word in DIRECTORY_CHANGES for word in words):
            relative_trusted = False
        if words[0] == "find":
            caches_only = find_deletes_only_caches(words)
            if caches_only is False:
                return None
            count += bool(caches_only)
            continue
        flags = [w for w in words[1:] if w.startswith("-") and w != "--"]
        if words[0] != "rm" or not any(RISKY_FLAG.fullmatch(f) for f in flags):
            continue
        targets = [w for w in words[1:] if not w.startswith("-")]
        if (
            not only_plain_flags(flags)
            or not targets
            or not all(is_disposable(t, cwd, relative_trusted=relative_trusted) for t in targets)
        ):
            return None
        count += 1
    return count


def decide(command: str, cwd: str) -> str | None:
    mentioned = len(RISKY_RM.findall(command))
    if mentioned == 0:
        return None
    try:
        stmts = statements(command)
    except ValueError:  # unbalanced quotes
        return "ask"
    harmless = harmless_rms(stmts, cwd)
    if harmless != mentioned:
        return "ask"
    return "allow" if harmless == len(stmts) else None


def main() -> None:
    event = json.load(sys.stdin)
    decision = decide(event["tool_input"]["command"], event["cwd"])
    if decision is None:
        return
    json.dump(
        {
            "hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": decision,
                "permissionDecisionReason": REASONS[decision],
            }
        },
        sys.stdout,
    )


if __name__ == "__main__":
    main()

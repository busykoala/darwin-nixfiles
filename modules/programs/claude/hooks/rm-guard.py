"""PreToolUse guard for Bash: a recursive or forced rm of regenerable caches,
of anything in a temporary folder or of anything in the project's own scratch
folder runs without a prompt; any other recursive or forced rm asks.

Decisions (no permission rule for rm is needed or wanted beside this hook):
  allow  the command is nothing but such rm statements
  ask    it holds a recursive or forced rm this script cannot prove harmless
  none   anything else, including a harmless rm inside a longer command, which
         then takes the normal permission path

An rm is harmless when it is the statement's first word, carries only -r/-R/
-f/-v flags and names only: regenerable directories (CACHE_DIRS) or something
in one, paths written as absolute below a temporary folder (TEMP_ROOTS), any
path in Claude's own temporary folder, or paths below the session directory's
scratch folders (SCRATCH_DIRS, e.g. <project>/temp/x). Paths are resolved
through symlinks first. Understood besides plain paths:
  - variables set to a plain value at the very start of the command and never
    mentioned as a bare word again (T=/tmp/x; rm -rf $T/y), unless the
    command sources a file or uses eval
  - one pair of double quotes around the whole path
  - * and ? in the last component, below a folder in a temporary folder
  - cd <temporary folder> && rm ..., up to the end of that && chain
Any other glob, variable, quote, backslash, ~ or .. is never harmless, and
after any other cd/pushd/popd a relative path is no longer trusted. It fails
closed: the hook entry sets onFailure "block".
"""

import json
import os
import re
import shlex
import sys

# Regenerable by name alone. Not build/, dist/, cache/ or data/: some projects
# keep things there that cannot be recreated. Not .cache either: ~/.cache is
# shared by every program.
CACHE_DIRS = frozenset(
    {
        "__pycache__",
        ".pytest_cache",
        ".ruff_cache",
        ".mypy_cache",
        ".hypothesis",
        ".tox",
        ".nox",
        ".venv",
        "node_modules",
        ".next",
        ".turbo",
        ".parcel-cache",
        ".nyc_output",
    }
)
# Scratch: nothing is kept there. Resolved, because /tmp is a symlink on macOS.
TEMP_ROOTS = tuple(os.path.realpath(root) for root in ("/tmp", "/var/folders"))
# Claude Code's own temporary folder: session scratchpads and task output.
OWN_TEMP = re.compile(re.escape(TEMP_ROOTS[0]) + r"/claude-\d+(/.)?")
# A project's own scratch folders (e.g. oiz-remote/temp, gitignored).
SCRATCH_DIRS = ("temp", "tmp")
DIRECTORY_CHANGES = frozenset({"cd", "pushd", "popd"})
PUNCTUATION = ";&|()"
PLAIN_FLAGS = re.compile(r"-[rRfv]+")
# A flag that makes rm recursive or forced: any option with r, R or f in it.
RISKY_FLAG = re.compile(r"--?[a-zA-Z-]*[rRf][a-zA-Z-]*")
# An rm word followed, before the next separator, by such a flag. Counted on
# the text, not on parsed words, so an rm inside quotes or a substitution counts too.
RISKY_RM = re.compile(r"(?<![\w.-])rm(?![\w.-])[^;&|\n]*?\s--?[a-zA-Z-]*[rRf]")
# The same, up to the end of the statement: what the prompt quotes.
RM_STATEMENT = re.compile(RISKY_RM.pattern + r"[^;&|\n]*")
# NAME=value at the start of a command, ended by a separator that keeps it in
# this shell. The value is plain text and earlier variables, maybe quoted.
ASSIGNMENT = re.compile(r"""\s*([A-Za-z_]\w*)=("?)([\w./@%+:,${}-]*)\2[ \t]*(?:;|&&|\n)""")
VARIABLE = re.compile(r"\$(?:\{([A-Za-z_]\w*)\}|([A-Za-z_]\w*)(?![\w:]))")
# May change any variable. "." only as a command: elsewhere it is a path.
SOURCES = re.compile(r"\b(?:source|eval)\s|(?:^|[;&|(\n])\s*\.\s")
UNSAFE = re.compile(r"""[*?\[\]$`~{}'"\\]""")
FIND_PLAIN = frozenset({"-type", "-maxdepth", "-mindepth"})  # take one value
FIND_FLAGS = frozenset({"-prune", "-depth"})
HARMLESS = (
    "a cache or other regenerable directory, a path in a temporary folder "
    f"or a path in the project's {'/ or '.join(SCRATCH_DIRS)}/"
)


def below(path: str, root: str) -> bool:
    """Strictly below root, never root itself."""
    return path.startswith(root + "/")


def is_literal(path: str) -> bool:
    """Names exactly what it says: no glob, variable, quote, backslash, ~ or .."""
    return UNSAFE.search(path) is None and ".." not in path.split("/")


def only_plain_flags(flags: list[str]) -> bool:
    return all(PLAIN_FLAGS.fullmatch(flag) for flag in flags)


def in_temp(real: str) -> bool:
    """Below a temporary folder, but not the folder all Claude sessions share."""
    return OWN_TEMP.fullmatch(real) is None and any(below(real, root) for root in TEMP_ROOTS)


def names_cache(real: str, cwd: str) -> bool:
    """A cache name below the session directory or else the home directory,
    not one in the way to it: a project may lie in a folder of that name."""
    for root in (os.path.realpath(cwd), os.path.expanduser("~")):
        if below(real, root):
            return bool(CACHE_DIRS & set(real[len(root) :].split("/")))
    return False


def expand_leading(command: str) -> str:
    """The command without its leading assignments, their values filled in.
    A name that is mentioned again other than as $NAME or ${NAME} may have been
    changed there (read, export, for, +=), so it stays unexpanded."""
    values: dict[str, str] = {}

    def fill(text: str) -> str:
        return VARIABLE.sub(lambda m: values.get(m[1] or m[2], m[0]), text)

    while match := ASSIGNMENT.match(command):
        values[match[1]] = fill(match[3])
        command = command[match.end() :]
    if "IFS" in values or SOURCES.search(command):
        return command
    for name in list(values):
        if re.search(rf"(?<![\w$])(?<!\$\{{){name}(?!\w)", command):
            del values[name]
    return fill(command)


def is_disposable(path: str, cwd: str, *, relative_trusted: bool, in_chain: bool) -> bool:
    if len(path) > 1 and path[0] == path[-1] == '"':
        path = path[1:-1]
    folder, _, last = path.rpartition("/")
    if re.search(r"[*?]", last) and folder.startswith("/") and is_literal(folder):
        # Its matches lie in the folder, and rm unlinks a matched symlink.
        return in_temp(os.path.realpath(folder)) and is_literal(re.sub(r"[*?]", "", last))
    parts = [part for part in path.split("/") if part]
    if not parts or not is_literal(path):
        return False
    absolute = path.startswith("/")
    if not absolute and not relative_trusted:
        # Unknown directory (after a cd): a cache directory by name only, and
        # without the trailing slash that makes rm follow a symlink.
        return not path.startswith("-") and parts[-1] in CACHE_DIRS and not path.endswith("/")
    full = (path if absolute else os.path.join(cwd, path)).rstrip("/")
    if os.path.islink(full):
        return False
    real = os.path.realpath(full)
    if names_cache(real, cwd):
        return True
    if (own := OWN_TEMP.match(real)) and own[1]:
        return True
    # Only a path written as absolute or after a cd there: a session may itself run below /tmp.
    if (absolute or in_chain) and in_temp(real):
        return True
    scratch = (os.path.join(os.path.realpath(cwd), name) for name in SCRATCH_DIRS)
    return any(below(real, root) for root in scratch)


def find_deletes_only_caches(words: list[str], cwd: str) -> bool | None:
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
        path = words[index]
        if not is_literal(path) or (path.startswith("/") and not names_cache(f"{path}/__pycache__", cwd)):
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


def statements(command: str) -> list[tuple[list[str], str]]:
    """The command split into statements of words, each with the separator after it. Quotes and backslashes stay
    in the words (non-POSIX mode), so a quoted or escaped separator is part of
    a word that UNSAFE rejects, never a separator; nothing is a comment."""
    lexer = shlex.shlex(command.replace("\n", " ; "), posix=False, punctuation_chars=PUNCTUATION)
    lexer.whitespace_split = True
    lexer.commenters = ""
    result: list[tuple[list[str], str]] = []
    words: list[str] = []
    for token in [*lexer, ";"]:
        if any(char not in PUNCTUATION for char in token):
            words.append(token)
        else:
            result.append((words, token))
            words = []
    return result


def harmless_rms(stmts: list[tuple[list[str], str]], cwd: str) -> tuple[int, bool] | None:
    """How many of the statements are a harmless recursive or forced rm, and
    whether there is nothing else but a cd into a temporary folder; or None if one of them is such an rm and not harmless."""
    count = 0
    nothing_else = True
    relative_trusted = True
    in_chain = False  # after `cd <temp> &&`: holds until another separator
    separator = ""
    for words, next_separator in stmts:
        if in_chain and separator != "&&":
            in_chain = relative_trusted = False
        # `a || cd x && rm` may skip the cd, `a | cd x` runs it in a subshell.
        cd_runs = separator not in ("||", "|", "|&")
        separator = next_separator
        if not words:
            continue
        if any(word in DIRECTORY_CHANGES for word in words):
            target = words[1].strip('"') if len(words) == 2 and words[0] == "cd" else ""
            real = os.path.realpath(target)
            in_chain = cd_runs and target.startswith("/") and is_literal(target) and in_temp(real)
            relative_trusted = in_chain
            if in_chain:
                cwd = real
                continue
        if words[0] == "find":
            caches_only = find_deletes_only_caches(words, cwd)
            if caches_only is False:
                return None
            count += bool(caches_only)
            nothing_else = nothing_else and bool(caches_only)
            continue
        flags = [w for w in words[1:] if w.startswith("-") and w != "--"]
        if words[0] != "rm" or not any(RISKY_FLAG.fullmatch(f) for f in flags):
            nothing_else = False
            continue
        targets = [w for w in words[1:] if not w.startswith("-")]
        if (
            not only_plain_flags(flags)
            or not targets
            or not all(is_disposable(t, cwd, relative_trusted=relative_trusted, in_chain=in_chain) for t in targets)
        ):
            return None
        count += 1
    return count, nothing_else


def decide(command: str, cwd: str) -> str | None:
    command = expand_leading(command.replace("\\\n", ""))
    mentioned = len(RISKY_RM.findall(command))
    if mentioned == 0:
        return None
    try:
        stmts = statements(command)
    except ValueError:  # unbalanced quotes
        return "ask"
    harmless = harmless_rms(stmts, cwd)
    if harmless is None or harmless[0] != mentioned:
        return "ask"
    return "allow" if harmless[1] else None


def reason(decision: str, command: str) -> str:
    if decision == "allow":
        return f"rm of nothing but {HARMLESS}"
    found = "; ".join(m.group().strip() for m in RM_STATEMENT.finditer(command.replace("\\\n", "")))
    return f"Deletes files: {found}\nNot provably {HARMLESS}."


def main() -> None:
    event = json.load(sys.stdin)
    command = event["tool_input"]["command"]
    decision = decide(command, event["cwd"])
    if decision is None:
        return
    json.dump(
        {
            "hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": decision,
                "permissionDecisionReason": reason(decision, command),
            }
        },
        sys.stdout,
    )


if __name__ == "__main__":
    main()

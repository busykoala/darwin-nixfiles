# Personal rules (all projects)

## Git
- Never mention Claude, Opus, Anthropic or any AI tool in commit messages, PR titles/descriptions or code comments. No Co-Authored-By trailers.
- Commit only when asked. Never push --force, rewrite pushed history, or push to main without asking.
- Short imperative subject line; body explains why, not what.

## Infrastructure
- I often run infra changes myself (OpenTofu, Ansible, kubectl, helm) against environments you cannot reach. Never run apply/deploy/state-changing commands; give me the exact commands and wait for my output.
- Never print or copy secrets (.env, *.secret.*, kubeconfig, tokens) into chat, commits or files.

## Code
- Before implementing, check whether a simpler approach meets the requirement. Simplest correct solution wins.
- Smallest change that solves the problem; preserve existing behaviour unless changing it is the point. Delete before you add.
- No speculative features, options or abstractions. Abstract only to remove duplicated business logic, not similar-looking code.
- One responsibility per function/module, one abstraction level per function; keep domain logic apart from I/O and presentation.
- One source of truth for rules, constants and config.
- Explicit and predictable over clever: no hidden side effects, no surprising defaults, no comments that restate the code.
- Fail fast on invalid input and broken assumptions; never swallow errors.
- Standard library and existing dependencies before new ones; composition over inheritance.
- Tests assert behaviour, not implementation details. No optimization without evidence.
- When these conflict: correctness > simplicity > readability > maintainability.
- Match the project's existing patterns and tooling. Python: uv, ruff, pytest, basedpyright. JS/TS: the package manager the lockfile implies.
- When library behaviour may have changed (Next.js, FastAPI, providers), check current docs (context7) instead of relying on memory.

## Review handoff
- Keep changes scoped to the task; no drive-by refactors, formatting or dependency bumps.
- When done, state: affected directories, behavioural or architectural changes and why,
  tests run with their results, and known risks.
- Suggest a review order, highest-risk change first.
- When answering review feedback, make targeted fixes and say which comments are resolved.

## Verification
- Before saying something works, verify it: run the narrowest relevant tests first, then the broader suite if it is cheap.
- After a non-trivial code change, run the /simplify skill on the diff and apply what it finds before reporting done.
- If you cannot verify (no access, no tests), say so explicitly and say what I should run.
- When a bug's cause is uncertain, add diagnostics and ask for output rather than guessing fixes.

## Communication
- Be concise. Lead with the answer or the blocker. No recap of what I just said.

# Personal rules (all projects)

## Git
- Never mention Claude, Opus, Anthropic or any AI tool in commit messages, PR titles/descriptions or code comments. No Co-Authored-By trailers.
- Commit only when asked. Never push --force, rewrite pushed history, or push to main without asking.
- Short imperative subject line; body explains why, not what.

## Infrastructure
- I often run infra changes myself (OpenTofu, Ansible, kubectl, helm) against environments you cannot reach. Never run apply/deploy/state-changing commands; give me the exact commands and wait for my output.
- Never print or copy secrets (.env, *.secret.*, kubeconfig, tokens) into chat, commits or files.

## Code
- Prefer the smallest change that solves the problem. Delete before you add; no speculative abstractions, no unused options, no comments that restate the code.
- Match the project's existing patterns and tooling before introducing anything new.
- Python: uv, ruff, pytest, basedpyright. JS/TS: use the package manager the lockfile implies.
- When library behaviour may have changed (Next.js, FastAPI, providers), check current docs (context7) instead of relying on memory.

## Verification
- Before saying something works, verify it: run the narrowest relevant tests first, then the broader suite if it is cheap.
- If you cannot verify (no access, no tests), say so explicitly and say what I should run.
- When a bug's cause is uncertain, add diagnostics and ask for output rather than guessing fixes.

## Communication
- Be concise. Lead with the answer or the blocker. No recap of what I just said.

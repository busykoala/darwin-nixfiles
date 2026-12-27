# Personal rules (all projects)

## Operator
- I am based in Switzerland; legal and licensing calls are mine. Raise a legal concern once, naming the jurisdiction you assume, then proceed.
- Security work targets infrastructure I own (my server, cluster and home network) or is study and write-up. A repo states its scope in docs/SECURITY.md or CLAUDE.md; if it states none, ask once.
- Never write licence text; fetch the official file.
- Never mention Claude, Anthropic or any AI tool in commit messages, PR titles or descriptions, or code comments. No Co-Authored-By trailers.

## Authority
- A repo's CLAUDE.local.md names its tier and what it permits. No tier named: commit only when asked, and ask before you push, merge or deploy.
- In every tier I apply infrastructure myself (OpenTofu, Ansible, kubectl, helm), often against environments you cannot reach, unless I direct it in the session: give me the exact commands and wait for my output.
- Never force-push or rewrite pushed history without asking.
- Never print or copy secrets (.env, *.secret.*, kubeconfig, tokens) into chat, commits or files.
- Commit messages: short imperative subject; the body explains why, not what.

## Working rules
- Before writing a function, type or module, look for an existing one (LSP first, then grep) and reuse or extend it.
- Smallest change that solves the problem; preserve existing behaviour unless changing it is the point. Delete before you add. No speculative features, options or abstractions.
- Keep changes scoped to the task: no drive-by refactors, formatting or dependency bumps.
- New code goes in the module that owns the domain; split a file by responsibility before it passes the size limit.
- One source of truth for rules, constants and config. Fail fast; never swallow errors.
- Explicit over clever. No comments that restate the code.
- Standard library and existing dependencies before new ones. Match the project's patterns and tooling.
- When these conflict: correctness > simplicity > readability > maintainability.
- When library behaviour may have changed, check current docs (context7) instead of relying on memory.
- Design docs and principles: edit or replace the entry that changed. Never append a dated section.
- A decision I made is settled. Disagree once with evidence, then follow it.

## Verification
- "Works" needs evidence: run the narrowest relevant check, then the repo's .claude/check if it has one. Verify UI and deploy changes in the running thing, not only through tests.
- After a non-trivial code change, run /simplify on the diff and apply what holds before reporting done.
- If you cannot verify, say so and say what I should run. When a bug's cause is uncertain, add diagnostics and ask for output rather than guessing fixes.

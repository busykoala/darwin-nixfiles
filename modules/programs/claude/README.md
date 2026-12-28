# Claude Code setup

Declared in `../claude-code.nix` (CLI, rules, LSP, hooks, settings) and
`../neovim.nix` + `../nvim/lua/nixfiles/plugins/claudecode.lua` (editor).
The scripts are packaged in `hooks/default.nix` and tested by `hooks/test.sh`
(`nix flake check`).

## What you get

| Piece | Effect |
| --- | --- |
| `CLAUDE.md` | Global rules, loaded in every session: operator facts, authority, working rules, verification. `nix flake check` fails when it, a rule or the output style outgrows its byte budget. |
| `output-styles/direct.md` | Tone and autonomy: result first, plain words, evidence for claims, one round of questions, then work to the end. |
| `rules/*.md` | Conventions for Python, TypeScript, infrastructure code, data and transactions, identity, and tests. Each loads only when Claude touches a matching file. |
| LSP (`lspServers`) | basedpyright, typescript-language-server, terraform-ls: Claude navigates by definitions/references and sees type errors right after each edit. |
| `post-edit` hook | After every Edit/Write, in this order. `format-file`: ruff / prettier+eslint / tofu fmt / nixpkgs-fmt / shellcheck, only where the project already uses the tool; unfixable lint goes back to Claude. `size-gate`: a source file over the line limit may not grow (it can still be edited and shrunk). |
| `stop-check` hook | When Claude wants to stop: runs the repo's `.claude/check`, or without one only the tests related to the changed files. A failure goes back to Claude; a tree state that failed blocks only once. |
| `rm-guard` hook | Before every Bash command: `rm -r/-f` of caches and other regenerable folders (`node_modules`, `.venv`, `.next`, …), temporary files and the project's `temp/` or `tmp/` runs without a prompt, any other one asks. |
| `pentest-scope` command and hook | Opens and closes the scope of a blackbox test; the testing tools are blocked outside it. |
| `require-summary` hook | A Bash command over 100 characters needs a description, so a permission prompt always says in words what the command does. |
| `claude-tier` | Sets what Claude may push, merge and deploy in a repo (see below). |
| `/project-setup` skill | Asks a few questions about a repo, new or existing, and sets it up: tier, check, size limit, short CLAUDE.md. |
| `/security-audit` skill | Audits a system or repo you own. `whitebox` (default) is read-only: scope in `docs/SECURITY.md`, scan as code, from outside and from inside (cluster, nodes, databases, messaging, identity provider), prove findings safely, plan the hardening. `blackbox <target>` attacks the running system from outside, with playbooks for web apps, nodes and clusters, data services and identity (see [Pentest scope](#pentest-scope)). Runs on Opus, because the Cyber Verification Program does not cover Fable. |
| Status line | `model · repo@branch* · ctx % · $cost` |
| Settings | Vim input mode, secret-file read deny list, confirmation for apply/destroy/force-push and for database, Kafka and secret-store access and sqlmap beyond proof, allowlist for read-only checks, ask before switching models on a flagged request. Merged into `~/.claude/settings.json` on switch (the file stays writable). |
| Neovim | claudecode.nvim: Claude in a right split, selection/buffer context, edits as native diffs. |

## One-time after switching

Install the plugins that `../claude-code.nix` declares `true`:

```sh
jq -r '.enabledPlugins | to_entries[] | select(.value) | .key' ~/.claude/settings.json \
  | xargs -n1 claude plugin install
```

Every other plugin is declared `false` there. To use superpowers in one repo:
`claude plugin enable superpowers@claude-plugins-official --scope local`.

## Per repository

Run `/project-setup` in a session, or set the pieces by hand. All of them are
untracked and globally git-ignored.

| File | Purpose |
| --- | --- |
| `CLAUDE.local.md` | Holds the tier line written by `claude-tier`. |
| `.claude/settings.local.json` | Holds the tier's permission rules, beside the repo's own. |
| `.claude/check` | Executable that proves a change is sound, in about two minutes at most. Run by the stop-check hook. |
| `.claude/size-gate` | First line a number or `off`, then one exempt repo-relative path per line. |

`claude-tier <tier>`, run inside the repo, sets what Claude may push, merge and
deploy there; without an argument it prints the tiers (`hands-off`, `ask`,
`ship`). In every tier force-pushes and tofu/kubectl/helm/ansible applies still
prompt. A linked worktree outside the repo folder gets the rules but not the
tier line, so Claude falls back to asking there.

## Pentest scope

`/security-audit blackbox <targets>` proposes the scope; approving that prompt
opens it. By hand, in any shell:

```sh
pentest-scope open app.example.ch '*.lab.example.ch' 192.0.2.0/28 \
  --exclude mail.lab.example.ch --hours 4   # default 4, at most 72
pentest-scope          # what is open, with resolved addresses
pentest-scope close
```

One scope is open at a time, for all sessions. Without one, attack tools (sqlmap,
ffuf, dalfox, katana, ...) reach only localhost; with one, nmap, naabu and nuclei
have to respect it too. Allowed calls are logged with their time in
`~/.local/state/pentest/log.tsv`. It guards against mistakes and is no sandbox:
curl, psql, kubectl and scripts are not checked. Start a blind test in an empty
folder, so that no repository's CLAUDE.md gives the answers away.

## Neovim keys (leader is `,`)

| Key | Action |
| --- | --- |
| `,ac` / `,af` | toggle / focus Claude |
| `,ar` / `,aC` | resume picker / continue last session |
| `,ab` | add current buffer as context |
| `,as` | visual: send selection; in oil: add file |
| `,aa` / `,ad` | accept / reject proposed diff (or `:w` / `:q` in the diff) |
| `,am` | pick model |
| `<C-]>` | leave the Claude terminal |
| `,gd` / `,gb` | CodeDiff: uncommitted changes / whole branch |
| `,rr` / `,rb` | review the working tree / the branch |
| `,rx` | send the review's comments into the Claude terminal |

Inside a review, `i` annotates a line and `r` marks a file reviewed and jumps
to the next unreviewed one. See `modules/programs/nvim/DOCS.md`.

## Opting out

- Stop check in a shell: `CLAUDE_RELATED_TESTS=0`
- Slow checks: `CLAUDE_RELATED_TESTS_TIMEOUT=300` (seconds, default 180)
- Size limit in a repo: `.claude/size-gate`

Per Python repo without a `.claude/check`, for precise test selection:
`uv add --dev pytest-testmon`.

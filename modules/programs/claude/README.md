# Claude Code setup

Declared in `../claude-code.nix` (CLI, rules, LSP, hooks, settings) and
`../neovim.nix` + `../nvim/lua/nixfiles/plugins/claudecode.lua` (editor).

## What you get

| Piece | Effect |
| --- | --- |
| `CLAUDE.md` | Global rules: no AI attribution, never apply infra, smallest diff, verify before "done". |
| LSP (`lspServers`) | basedpyright, typescript-language-server, terraform-ls: Claude navigates by definitions/references and sees type errors right after each edit. |
| `format-file` hook | After every Edit/Write: ruff / prettier+eslint / tofu fmt / nixpkgs-fmt / shellcheck, only where the project already uses the tool. Unfixable lint goes back to Claude. |
| `related-tests` hook | When Claude wants to stop: runs only tests related to the changed files (`pytest --testmon` if installed, else `test_<module>.py`; `vitest related` / `jest --findRelatedTests`). Failures go back to Claude once per tree state. |
| Status line | `model · repo@branch* · ctx % · $cost` |
| Settings | Vim input mode, secret-file read deny list, confirmation for apply/destroy/force-push, allowlist for read-only checks. Merged into `~/.claude/settings.json` on switch (the file stays writable). |
| Neovim | claudecode.nvim: Claude in a right split, selection/buffer context, edits as native diffs. |

## One-time after switching

```sh
claude plugin install context7@claude-plugins-official
claude plugin install pr-review-toolkit@claude-plugins-official
claude plugin install claude-md-management@claude-plugins-official
```

Per Python repo, for precise test selection: `uv add --dev pytest-testmon`.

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

- Related tests in one repo: `touch .claude/no-related-tests`
- Related tests in a shell: `CLAUDE_RELATED_TESTS=0`
- Slow suites: `CLAUDE_RELATED_TESTS_TIMEOUT=300` (seconds, default 180)

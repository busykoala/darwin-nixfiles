# Neovim Setup Quick Reference

Leader key: `,`

This setup is change-centric: you mostly read and review what Claude wrote
rather than navigate files. It is centered around native Neovim LSP, Snacks,
Oil, Trouble, Gitsigns, Neogit, CodeDiff, review.nvim and render-markdown.

## Find And Search

| Key | Action |
| --- | --- |
| `,/` | Grep project |
| `,b` | Buffer picker |
| `,ff` | Smart file finder |
| `,fr` | Recent files |
| `,sh` | Help pages |
| `,sk` | Keymaps |
| `,sm` | Marks |

## File Editing

| Key | Action |
| --- | --- |
| `<C-n>` | Open Oil in the current window |

Oil edits directories as buffers, so rename, move, create, and delete files by
editing the listing and writing the buffer.

## Movement

| Key | Action |
| --- | --- |
| `]r` | Next word reference |
| `[r` | Previous word reference |

## Code

| Key | Action |
| --- | --- |
| `gd` | Go to definition |
| `gy` | Go to type definition |
| `gri` | Go to implementation (native) |
| `grr` | References (native) |
| `gra` / `grn` | Code action / rename (native; `,ca`/`,cr` are shorthands) |
| `gO` | Document symbols (native) |
| `[d` / `]d` | Previous / next diagnostic (native) |
| `,ca` | Code action |
| `,cf` | Format buffer or selection |
| `,cl` | Run linters |
| `,cr` | Rename symbol |
| `<C-/>` (or `<C-_>`) | Toggle comment (native `gc` / `gcc`) |

Completion is provided by `blink.cmp`. Formatting uses `conform.nvim`, linting
uses `nvim-lint`, and language intelligence uses native Neovim LSP.

## Diagnostics

| Key | Action |
| --- | --- |
| `,xx` | Toggle Trouble diagnostics |
| `,xX` | Toggle Trouble diagnostics for current buffer |
| `,xs` | Toggle Trouble symbols |
| `,xl` | Toggle Trouble LSP view |

## Git

| Key | Action |
| --- | --- |
| `,gg` | Open Neogit |
| `,gd` | Uncommitted changes (CodeDiff) |
| `,gb` | Branch changes against `main` (CodeDiff) |
| `,gh` | Repository history (CodeDiff) |
| `,gs` | Changed files picker |
| `,gf` | Current file history |
| `,gp` | Preview hunk |
| `]h` / `[h` | Next / previous hunk |

Inside CodeDiff: `q` close, `,e` focus the change tree, `,E` toggle it,
`]c` / `[c` hunk, `]f` / `[f` file, `-` stage, `t` toggle layout, `g?` help.
Staging lives in Neogit and the CodeDiff tree only, never in Gitsigns, so there
is one place to do it.

`git mergetool` opens the same three-way CodeDiff view.

## Claude

| Key | Action |
| --- | --- |
| `,ac` | Toggle Claude |
| `,af` | Focus Claude |
| `,ar` | Resume a session |
| `,aC` | Continue the last session |
| `,ab` | Add the current buffer as context |
| `,as` | Send selection (visual) or add the file under the cursor in Oil |
| `,aa` | Accept the proposed diff (also `:w`) |
| `,ad` | Reject the proposed diff (also `:q`) |
| `,am` | Select model |

Inside the Claude terminal keys go to Claude, so window movement needs terminal
mappings: `<C-]>` returns to the previous window and `<C-w>` + `hjkl`/arrows
moves between splits.

## Review

The review loop for agent-written code: read the change, annotate it, send the
annotations back, repeat.

| Key | Action |
| --- | --- |
| `,rr` | Review working tree |
| `,rb` | Review branch against `main` |
| `,rc` | Review commits |
| `,rx` | Send review to Claude |

Inside a review: `i` annotate the line, `F` annotate the file, `r` mark
reviewed and jump to the next unreviewed file, `<Tab>` / `<S-Tab>` cycle
unreviewed files, `]n` / `[n` cycle comments, `c` list them, `C` export, `?`
help.

`,rx` and `C` send the markdown straight into the running Claude terminal,
falling back to the clipboard with a warning when no terminal is open. Closing
with `q` sends too, but then **archives and clears every comment** — use `C`
when the review should stay open for another round. Comments persist per
repository in `~/.local/share/nvim/review/`, and a reviewed mark is invalidated
when either side of its hunk changes.

Inside a review buffer the `,c*` localleader maps (add/edit comment) shadow the
global `,cf` (format) and `,cr` (rename) until the review closes.

## Markdown And Notes

Markdown buffers are rendered inline with `render-markdown.nvim`.
Use `,uc` to toggle Markdown conceal.

## Terminal And Images

| Key | Action |
| --- | --- |
| `,tt` | Toggle right-side terminal |
| `<Esc><Esc>` | Leave terminal mode |
| `,ih` | Image hover preview |

## UI Toggles

| Key | Action |
| --- | --- |
| `,us` | Toggle spelling |
| `,uw` | Toggle wrap |
| `,uL` | Toggle relative number |
| `,ud` | Toggle diagnostics |
| `,ui` | Toggle indent guides |
| `,ul` | Toggle line numbers |
| `,uc` | Toggle conceal |
| `,uT` | Toggle Treesitter |
| `,uh` | Toggle inlay hints |
| `,un` | Dismiss notifications |
| `,nh` | Notification history |

# Darwin Nixfiles

nix-darwin + home-manager for two hosts: `Matthiass-MacBook-Air` and
`matthiass-macbook-pro`. Determinate Nix owns the daemon, so `nix.enable = false`.
Homebrew is limited to GUI apps and the Android SDK root, which `sdkmanager`
has to write into.

## Bootstrap

```bash
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

git clone git@github.com:busykoala/darwin-nixfiles.git ~/nixfiles
cd ~/nixfiles

# First switch, before darwin-rebuild is on PATH
sudo -H nix run .#darwin-rebuild -- switch --flake .#$(hostname -s)
```

## Daily

```bash
make rebuild             # switch this host, then repair Little Snitch rules
make check               # flake check, fmt, statix, deadnix, dry-run both hosts
make format              # nix fmt + statix + deadnix
make update              # flake update + brew update, then rebuild
make clean               # GC store paths older than 7d
make deep-clean          # aggressive; requires REALLY_DEEP_CLEAN=1
make littlesnitch-rules  # repair the Little Snitch model only
make kill-tmux           # kill the 'main' session
```

`make rebuild` resolves the host from `hostname -s`, which must match a flake
output. To target one explicitly, skipping post-rebuild maintenance:

```bash
sudo -H darwin-rebuild switch --flake .#matthiass-macbook-pro
```

## Keymaps

Leader is `,`. Full Neovim reference: `modules/programs/nvim/DOCS.md`.

### Review and git

The core loop: read what the agent changed, annotate it, send the notes back.

| Key | Action |
| --- | --- |
| `,gd` | Uncommitted changes (CodeDiff) |
| `,gb` | Whole branch against `main` |
| `,gh` | Repository history |
| `,gs` / `,gf` | Changed-files picker / current file history |
| `,gg` | Neogit |
| `]h` / `[h` | Next / previous hunk |
| `,gp` | Preview hunk |
| `,rr` / `,rb` | Review working tree / branch |
| `,rx` | Send review comments to Claude |

In CodeDiff: `q` close, `,e` focus change tree, `]c` / `[c` hunk, `-` stage,
`g?` help. In a review: `i` annotate, `r` mark reviewed and advance, `<Tab>`
next unreviewed, `?` help.

### Claude

| Key | Action |
| --- | --- |
| `,ac` / `,af` | Toggle / focus Claude |
| `,ar` | Resume a session |
| `,ab` / `,as` | Add buffer / send selection as context |
| `,aa` / `,ad` | Accept / reject a proposed diff |
| `<C-]>` | Leave the Claude terminal |

### Navigate and code

| Key | Action |
| --- | --- |
| `,ff` / `,/` / `,b` | Files / grep / buffers |
| `<C-n>` | Oil (edit directories as buffers) |
| `gd` / `gr` | Definition / references |
| `,ca` / `,cr` / `,cf` | Code action / rename / format |
| `,xx` | Diagnostics (Trouble) |
| `,tt` | Toggle terminal |
| `<C-/>` | Toggle comment |

### tmux and shell

Prefix is `C-a`. kitty always attaches to the single session `main`.

| Key / alias | Action |
| --- | --- |
| `C-a \|` / `C-a -` | Split horizontal / vertical |
| `yy` | yazi, changing the shell's directory on exit |
| `la` / `ls` | `eza -hal --icons` / `eza` |
| `k` / `tf` | `kubectl` / `tofu` |
| `gs` / `gd` / `gcm` | git status / diff / commit -m |
| `fuzzy` | ripgrep piped through `sk` |

## Services

LanguageTool runs at `http://localhost:8081`, used by the browser extension and
Neovim's `ltex` LSP.

## Widelands

Installed as a Homebrew formula. A rebuild generates `/Applications/Widelands.app`
so it opens from Finder or Raycast; `/opt/homebrew/bin/widelands` runs it directly.

## Little Snitch

Rebuilds change `/nix/store/...` paths, so rules pointing at Nix executables go
stale even when the app is unchanged. `littlesnitch-nix-rules` remaps them to the
active profile closure, resolves Nix launcher scripts to the signed executable,
refreshes SHA256 code requirements, and prunes stale `type: none` ones. It runs
on activation and again from `make rebuild`.

```bash
sudo littlesnitch-nix-rules --unresolved  # preview
sudo littlesnitch-nix-rules --apply       # apply
```

`--apply` refuses to restore the model while stale paths or SHA256 identifiers
are unmapped. Use `--allow-unresolved` only after reviewing those entries.

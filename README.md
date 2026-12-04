# Darwin Nixfiles

nix-darwin + home-manager for two hosts: `Matthiass-MacBook-Air` and
`Matthiass-MacBook-Pro`. Determinate Nix owns the daemon, so `nix.enable = false`.
Homebrew covers what Nix cannot own on macOS: GUI app casks, Mac App Store
apps via `masApps`, and the Android SDK root that `sdkmanager` has to write
into. `onActivation.cleanup = "uninstall"` makes those lists the single
source of truth - anything brew-installed by hand disappears on the next
rebuild. New host note: adopting already-installed apps needs the App
Management permission (System Settings -> Privacy & Security) granted to the
terminal running the rebuild; use Terminal.app, whose path survives updates.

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
make                     # list targets (default)
make rebuild             # switch this host (repairs LS rules on activation)
make check               # format, lint, dry-run build every host
make update              # flake update + brew update, then rebuild
make clean               # Nix GC (7d) + brew cleanup
make littlesnitch-rules  # repair LS rules without a full rebuild
```

`make check` rewrites sources rather than only reporting, so run it before
committing; CI asserts the tree is already clean.

`make rebuild` resolves the host from `hostname -s`, which must match a flake
output. The host attributes are the names macOS derives from `ComputerName`.
To target the other host, or this one from a renamed machine:

```bash
sudo -H darwin-rebuild switch --flake .#Matthiass-MacBook-Pro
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
| `gd` / `grr` | Definition / references (native `gra`/`grn`/`gri` too) |
| `,ca` / `,cr` / `,cf` | Code action / rename / format |
| `,xx` | Diagnostics (Trouble) |
| `,tt` | Toggle terminal |
| `<C-/>` | Toggle comment |

### tmux and shell

Prefix is `C-a`. kitty always attaches to the single session `main`.
Clipboard history: `⌘⇧V` (Tinycast; `Enter` pastes).

| Key / alias | Action |
| --- | --- |
| `C-a \|` / `C-a -` | Split horizontal / vertical |
| `yy` | yazi, changing the shell's directory on exit |
| `la` | `eza -hal --icons` |
| `z <dir>` | zoxide jump |
| `k` / `tf` | `kubectl` / `tofu` |
| `gs` / `gd` / `gcm` | git status / diff / commit -m |
| `fuzzy` | ripgrep piped through `sk` |

## Services

LanguageTool runs at `http://127.0.0.1:8081` (port defined once in
`modules/lib/constants.nix`), used by the browser extension.

## Little Snitch

Rebuilds change `/nix/store/...` paths, so rules pointing at Nix executables go
stale even when the app is unchanged. `littlesnitch-nix-rules` remaps them to the
active profile closure, resolves Nix launcher scripts to the signed executable,
refreshes SHA256 code requirements, and prunes stale `type: none` ones. It runs
automatically on activation, so `make rebuild` covers it.

```bash
sudo littlesnitch-nix-rules               # compute only; writes the repaired
                                          # model file, restores nothing
sudo littlesnitch-nix-rules --unresolved  # also list unmappable references
sudo littlesnitch-nix-rules --apply       # back up, then restore the model
```

Without `--apply` nothing is restored, but the repaired model is still written
to `~/Library/Application Support/LittleSnitchNixRules/`. `--apply` refuses to
restore while stale paths or SHA256 identifiers are unmapped; use
`--allow-unresolved` only after reviewing those entries. `--prune-dead`
additionally drops rules whose executable no longer exists - rules accumulated
by uninstalled apps survive forever otherwise.

A curated baseline rule group lives at `assets/littlesnitch/dev-baseline.lsrules`:
domain-scoped allows for registries and Nix caches, so routine development
traffic needs no per-binary rules that rot with every store path change.
Subscribe each machine to the file's raw GitHub URL in Little Snitch >
Rule Groups.

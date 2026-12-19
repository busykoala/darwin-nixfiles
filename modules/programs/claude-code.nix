{ config, pkgs, lib, ... }:
# Claude Code: global rules, LSP code intelligence, hooks, status line and
# settings, declared here.
#
# ~/.claude/settings.json stays a normal, writable file: Claude Code itself
# writes to it (/config, /plugin install, permission approvals). On every
# switch the `managedSettings` below are merged into it: managed keys win and
# their arrays (permissions, hooks, plugins) are replaced wholesale, so the
# repo can also retract entries; keys absent from managedSettings are left
# alone.
let
  hook = name: runtimeInputs:
    pkgs.writeShellApplication {
      name = "claude-${name}";
      inherit runtimeInputs;
      text = builtins.readFile ./claude/hooks/${name}.sh;
    };

  formatFile = hook "format-file" (with pkgs; [
    coreutils
    gnugrep
    jq
    nixpkgs-fmt
    opentofu
    ruff
    shellcheck
  ]);

  relatedTests = hook "related-tests" (with pkgs; [
    coreutils
    findutils
    git
    gnugrep
    jq
  ]);

  statusline = hook "statusline" (with pkgs; [ coreutils git jq ]);

  managedSettings = {
    # No AI attribution in commits or PRs.
    attribution = {
      commit = "";
      pr = "";
    };

    # Claude Code replaces Node's trust store with its own (stores=bundled,
    # system) and reads neither SSL_CERT_FILE nor NIX_SSL_CERT_FILE, so HTTPS
    # MCP servers fail with UNABLE_TO_GET_ISSUER_CERT_LOCALLY. Set here as well
    # as in home.sessionVariables, so it holds when launched without a shell.
    env = {
      NODE_EXTRA_CA_CERTS = (import ../lib/constants.nix).keychainCert;
    };

    editorMode = "vim";

    statusLine = {
      type = "command";
      command = "${statusline}/bin/claude-statusline";
      padding = 0;
    };

    hooks = {
      PostToolUse = [{
        matcher = "Edit|Write";
        hooks = [{
          type = "command";
          command = "${formatFile}/bin/claude-format-file";
          timeout = 60;
        }];
      }];
      Stop = [{
        hooks = [{
          type = "command";
          command = "${relatedTests}/bin/claude-related-tests";
          timeout = 240;
        }];
      }];
    };

    permissions = {
      # Claude's file tools never read these (note: does not cover `cat` via Bash).
      deny = [
        "Read(**/.env)"
        "Read(**/.env.local)"
        "Read(**/.env.production)"
        "Read(**/*.secret.tfvars)"
        "Read(**/values.secret.yaml)"
        "Read(**/kubeconfig)"
        "Read(**/kube-config)"
        "Read(**/*.pem)"
        "Read(**/*.key)"
        "Read(**/GIT_CRYPT_KEY*)"
        "Read(~/.ssh/**)"
        "Read(~/.kube/**)"
        "Read(~/.aws/**)"
      ];
      # Always confirm state-changing infra and destructive git operations.
      ask = [
        "Bash(git push --force*)"
        "Bash(git push -f*)"
        "Bash(git reset --hard*)"
        "Bash(tofu apply*)"
        "Bash(tofu destroy*)"
        "Bash(tofu state *)"
        "Bash(terraform apply*)"
        "Bash(kubectl apply*)"
        "Bash(kubectl delete*)"
        "Bash(helm install*)"
        "Bash(helm upgrade*)"
        "Bash(helm uninstall*)"
        "Bash(ansible-playbook*)"
        "Bash(rm -rf*)"
      ];
      # Read-only / local checks that otherwise prompt all the time.
      allow = [
        "Bash(git status*)"
        "Bash(git diff*)"
        "Bash(git log*)"
        "Bash(git show*)"
        "Bash(git branch*)"
        "Bash(rg *)"
        "Bash(fd *)"
        "Bash(ruff *)"
        "Bash(uv run pytest*)"
        "Bash(uv run ruff*)"
        "Bash(uv run basedpyright*)"
        "Bash(pnpm test*)"
        "Bash(pnpm lint*)"
        "Bash(npm test*)"
        "Bash(npm run lint*)"
        "Bash(npx vitest*)"
        "Bash(tofu fmt*)"
        "Bash(tofu validate*)"
        "Bash(shellcheck *)"
        "Bash(nix eval *)"
        "Bash(nix flake check*)"
      ];
    };

    # Marketplace plugins (install once, see README in this folder).
    enabledPlugins = {
      "context7@claude-plugins-official" = true;
      "pr-review-toolkit@claude-plugins-official" = true;
      "claude-md-management@claude-plugins-official" = true;
    };
  };

  managedJson = (pkgs.formats.json { }).generate "claude-managed-settings.json" managedSettings;

  # Managed keys are authoritative: a recursive merge where arrays (permissions,
  # hooks, enabledPlugins) are replaced, so removing an entry here removes it on
  # the machine. Keys absent from managedSettings are left alone. Permissions
  # added locally via /config will be reverted on switch; add them here instead.
  mergeFilter = pkgs.writeText "claude-settings-merge.jq" ''
    . * $managed[0]
  '';
in
{
  programs.claude-code = {
    enable = true;
    package = pkgs.claude-code;

    context = ./claude/CLAUDE.md;

    # Real code intelligence (go-to-definition, references, diagnostics after
    # edits) instead of grep, using the language servers already installed.
    lspServers = {
      python = {
        command = "${pkgs.basedpyright}/bin/basedpyright-langserver";
        args = [ "--stdio" ];
        extensionToLanguage = {
          ".py" = "python";
          ".pyi" = "python";
        };
      };
      typescript = {
        command = "${pkgs.typescript-language-server}/bin/typescript-language-server";
        args = [ "--stdio" ];
        extensionToLanguage = {
          ".ts" = "typescript";
          ".tsx" = "typescriptreact";
          ".js" = "javascript";
          ".jsx" = "javascriptreact";
          ".mts" = "typescript";
          ".mjs" = "javascript";
        };
      };
      terraform = {
        command = "${pkgs.terraform-ls}/bin/terraform-ls";
        args = [ "serve" ];
        extensionToLanguage = {
          ".tf" = "terraform";
          ".tfvars" = "terraform-vars";
        };
      };
    };
  };

  # The pyright-lsp plugin starts pyright-langserver from PATH.
  home.packages = [ pkgs.pyright ];

  home.activation.claudeSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    settings="${config.home.homeDirectory}/.claude/settings.json"
    run mkdir -p "$(dirname "$settings")"
    current='{}'
    if [ -s "$settings" ]; then current="$(cat "$settings")"; fi
    merged_tmp="$(mktemp)"
    printf '%s' "$current" \
      | ${pkgs.jq}/bin/jq --slurpfile managed ${managedJson} -f ${mergeFilter} \
      > "$merged_tmp"
    run mv "$merged_tmp" "$settings"
  '';
}

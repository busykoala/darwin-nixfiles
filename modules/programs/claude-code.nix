{ pkgs, ... }:
# Claude Code: global rules, output style, path-scoped rules, LSP code
# intelligence, hooks, status line, settings and the claude-tier command.
#
# ~/.claude/settings.json stays a normal, writable file: Claude Code itself
# writes to it (/config, /plugin install, permission approvals). On every
# switch the `settings` below are merged into it (mutableSettings): declared
# keys win and their arrays (permissions, hooks) are replaced wholesale, so the
# repo can also retract entries; keys not declared here are left alone. A
# plugin is therefore switched off by declaring it `false`, not by leaving it
# out.
let
  inherit (pkgs) lib;
  scripts = import ./claude/hooks { inherit pkgs; };

  # Both rules for `tool ... word`: a prefix rule does not match when options
  # precede the word (`kubectl -n x delete`), so each needs a second pattern.
  anywhere = tool: word: [ "Bash(${tool} ${word}*)" "Bash(${tool} * ${word}*)" ];
in
{
  programs.claude-code = {
    enable = true;
    package = pkgs.claude-code;
    mutableSettings = true;

    context = ./claude/CLAUDE.md;
    outputStyles.direct = ./claude/output-styles/direct.md;
    # Loaded only when Claude touches a file matching a rule's `paths`.
    rulesDir = ./claude/rules;
    skills = {
      project-setup = ./claude/skills/project-setup;
      security-audit = ./claude/skills/security-audit;
    };

    settings = {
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
      outputStyle = "Direct";

      # Ask before a flagged request is re-run on an older model.
      switchModelsOnFlag = false;

      statusLine = {
        type = "command";
        command = lib.getExe scripts.statusline;
        padding = 0;
      };

      hooks = {
        PreToolUse = [{
          matcher = "Bash";
          hooks = [{
            type = "command";
            command = lib.getExe scripts.rmGuard;
            timeout = 10;
            onFailure = "block";
          }
            {
              type = "command";
              command = lib.getExe scripts.requireSummary;
              timeout = 10;
            }
            {
              type = "command";
              command = "${lib.getExe scripts.pentestScope} guard";
              timeout = 10;
              onFailure = "block";
            }];
        }];
        PostToolUse = [{
          matcher = "Edit|Write";
          hooks = [{
            type = "command";
            command = lib.getExe scripts.postEdit;
            timeout = 90;
          }];
        }];
        Stop = [{
          hooks = [{
            type = "command";
            command = lib.getExe scripts.stopCheck;
            timeout = 240;
          }];
        }];
      };

      permissions = {
        # Claude's file tools never read these. For Bash (`cat`) the rules are
        # best effort only.
        deny = [
          "Read(**/.env)"
          "Read(**/.env.local)"
          "Read(**/.env.production)"
          "Read(**/*.secret.tfvars)"
          "Read(**/values.secret.yaml)"
          "Read(**/kubeconfig)"
          "Read(**/kube-config)"
          "Read(**/*kubeconfig.yaml)"
          "Read(**/*.tfstate)"
          "Read(**/*.tfstate.*)"
          "Read(**/*.pem)"
          "Read(**/*.key)"
          "Read(**/GIT_CRYPT_KEY*)"
          "Read(~/.ssh/**)"
          "Read(~/.kube/**)"
          "Read(~/.aws/**)"
          # Prints stored credentials into the transcript.
          "Bash(git credential*)"
          # Only the pentest-scope command writes the scope.
          "Edit(~/.local/state/pentest/**)"
        ];
        # Always confirm state-changing infra and destructive git operations,
        # whatever a project allows.
        # No rule for `rm -rf`: the rm-guard hook decides, and an ask rule
        # would override its allow for caches and temporary files.
        ask = lib.flatten
          (lib.mapAttrsToList (tool: map (anywhere tool)) {
            "git push" = [ "--force" "-f" "+" "--delete" ];
            "git reset" = [ "--hard" ];
            tofu = [ "apply" "destroy" "state" ];
            terraform = [ "apply" ];
            kubectl = [ "apply" "delete" ];
            helm = [ "install" "upgrade" "uninstall" ];
            # `kv` and `read` also print secret values.
            bao = [ "kv" "read" "write" "patch" "delete" "operator" "policy" "auth" "secrets" "token" "unwrap" "lease" "audit" ];
            # Past proving an injection: reading data, shells, writes.
            sqlmap = [ "-a" "--all" "--dump" "--passwords" "--sql-" "--os-" "--file-" "--udf-inject" "--priv-esc" "--reg-" "--risk 3" "--risk=3" ];
            # `consume` prints message contents, which can be personal data.
            kafkactl = [ "alter" "clone" "consume" "create" "delete" "produce" "reset" ];
            # fd and rg are allowed below; these flags make them run a command.
            fd = [ "-x" "-X" "--exec" ];
            rg = [ "--pre" ];
          }) ++ [
          "Bash(ansible-playbook*)"
          "Bash(uv run ansible-playbook*)"
          # A rule cannot tell a SELECT from a DELETE.
          "Bash(psql*)"
          # Approving this prompt is what defines the scope of a pentest.
          "Bash(pentest-scope open*)"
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

      # Marketplace plugins (install once, see README in this folder). Built-in
      # /code-review, /simplify and /doctor cover what the review and CLAUDE.md
      # plugins did; `lspServers` below replaces the two LSP plugins.
      # superpowers is enabled per project where its workflow is wanted.
      enabledPlugins = {
        "context7@claude-plugins-official" = true;
        "frontend-design@claude-plugins-official" = true;
        "playwright@claude-plugins-official" = true;
        "claude-security@claude-plugins-official" = true;
        "superpowers@claude-plugins-official" = false;
        # The copy synced from the claude.ai account loads as soon as the
        # marketplace one is off.
        "superpowers@synced" = false;
        "pr-review-toolkit@claude-plugins-official" = false;
        "code-simplifier@claude-plugins-official" = false;
        "claude-md-management@claude-plugins-official" = false;
        "pyright-lsp@claude-plugins-official" = false;
        "typescript-lsp@claude-plugins-official" = false;
      };
    };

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
        # Applies only where a project configures no checker of its own, such
        # as scratch scripts: basedpyright's default there is its strictest
        # set, which floods a session with diagnostics.
        settings.basedpyright.analysis.typeCheckingMode = "standard";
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

  home.packages = [ scripts.tier scripts.pentestScope ];
}

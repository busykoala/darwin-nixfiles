{
  description = "Darwin configuration (stable)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
    darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, home-manager, darwin, ... }:
    let
      allowedUnfreePackages = [
        "claude-code"
        "roomeqwizard"
      ];

      allowListedUnfree = pkg:
        builtins.elem (nixpkgs.lib.getName pkg) allowedUnfreePackages;

      # Shared darwin system builder — call with per-host values.
      mkDarwinConfig = { userName, sshIdentityFile }: darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        specialArgs = {
          inherit allowListedUnfree userName;
        };
        modules = [
          ./darwin.nix
          {
            # Tie each generation back to the commit it was built from.
            system.configurationRevision = self.rev or self.dirtyRev or null;
          }
          {
            # Determinate Nix manages the Nix installation and daemon.
            # Keep nix-darwin from writing nix.conf or managing nix services.
            nix.enable = false;
          }
          home-manager.darwinModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "before-home-manager";
              users.${userName} = import ./home.nix;
              extraSpecialArgs = {
                inherit sshIdentityFile;
              };
            };
          }
        ];
      };
      hosts = {
        Matthiass-MacBook-Air = {
          userName = "busykoala";
          sshIdentityFile = "~/.ssh/id_ed25519";
        };

        Matthiass-MacBook-Pro = {
          userName = "speedy";
          sshIdentityFile = "~/.ssh/id_rsa";
        };
      };
    in
    {
      darwinConfigurations = builtins.mapAttrs (_: mkDarwinConfig) hosts;

      apps.aarch64-darwin.darwin-rebuild = {
        type = "app";
        program = "${darwin.packages.aarch64-darwin.darwin-rebuild}/bin/darwin-rebuild";
        meta.description = "Run darwin-rebuild from the locked nix-darwin input";
      };

      formatter.aarch64-darwin =
        nixpkgs.legacyPackages.aarch64-darwin.nixpkgs-fmt;

      # The one definition of the lint suite; `make check` and CI both reach
      # it through `nix flake check`, so the two cannot drift.
      checks.aarch64-darwin =
        let
          pkgs = nixpkgs.legacyPackages.aarch64-darwin;
          claude = import ./modules/programs/claude/hooks { inherit pkgs; };
        in
        {
          lint = pkgs.runCommandLocal "nixfiles-lint"
            {
              nativeBuildInputs = with pkgs; [ deadnix jq nixpkgs-fmt ruff shellcheck statix stylua ];
            }
            ''
              cd ${self}
              nixpkgs-fmt --check .
              statix check .
              deadnix --fail .
              ruff check --no-cache scripts/ modules/programs/claude/hooks/
              shellcheck assets/tmux-status-right.sh modules/programs/claude/hooks/test.sh
              stylua --check modules/programs/nvim/
              jq -e . assets/littlesnitch/dev-baseline.lsrules > /dev/null

              # Text Claude loads into every session (or every matching one)
              # may not grow unnoticed: over budget, shorten it or move it.
              budget() {
                local max="$1" file bytes
                shift
                for file in "$@"; do
                  bytes="$(wc -c < "$file")"
                  if [ "$bytes" -gt "$max" ]; then
                    echo "$file is $bytes bytes, budget $max" >&2
                    exit 1
                  fi
                done
              }
              budget 3000 modules/programs/claude/CLAUDE.md
              budget 1500 modules/programs/claude/rules/*.md modules/programs/claude/output-styles/*.md
              touch $out
            '';

          # The hook scripts run against sample payloads; building them also
          # runs shellcheck over each one.
          claude-hooks = pkgs.runCommandLocal "claude-hooks-test"
            {
              nativeBuildInputs = (with pkgs; [ coreutils git jq ])
                ++ builtins.attrValues claude;
            }
            ''
              bash ${./modules/programs/claude/hooks/test.sh}
              touch $out
            '';
        };
    };
}

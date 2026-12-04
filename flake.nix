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
              ruff check --no-cache scripts/
              shellcheck assets/tmux-status-right.sh
              stylua --check modules/programs/nvim/
              jq -e . assets/littlesnitch/dev-baseline.lsrules > /dev/null
              touch $out
            '';
        };
    };
}

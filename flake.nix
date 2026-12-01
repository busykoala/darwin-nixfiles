{
  description = "Darwin configuration (stable)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
    darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    # Unstable is only for codediff.nvim: stable 26.05 still ships 2.45.x
    # against a current 4.x and review.nvim tracks its API closely.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, darwin, ... }:
    let
      allowedUnfreePackages = [
        "claude-code"
        "roomeqwizard"
      ];

      allowListedUnfree = pkg:
        builtins.elem (nixpkgs.lib.getName pkg) allowedUnfreePackages;

      # Unstable package set, used only for selected packages (e.g. azure-cli)
      pkgsUnstable = import nixpkgs-unstable {
        system = "aarch64-darwin";
        config = {
          allowUnfreePredicate = allowListedUnfree;
        };
      };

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
                inherit pkgsUnstable sshIdentityFile;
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

        matthiass-macbook-pro = {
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
    };
}

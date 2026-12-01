{ config, pkgs, userName, allowListedUnfree, ... }:

let
  littlesnitchCli = "/Applications/Little Snitch.app/Contents/Components/littlesnitch";
in
{
  imports = [
    ./modules/homebrew.nix
    ./modules/services
  ];

  nixpkgs = {
    hostPlatform = "aarch64-darwin";
    config.allowUnfreePredicate = allowListedUnfree;
  };

  programs.zsh.enable = true;

  system = {
    stateVersion = 4;
    primaryUser = userName;

    defaults = {
      dock = {
        autohide = true;
        orientation = "bottom";
        persistent-apps = [ ];
        show-recents = false;
        wvous-br-corner = 14; # Quick Note
      };
      NSGlobalDomain = {
        AppleInterfaceStyle = "Dark";
        NSAutomaticCapitalizationEnabled = false;
        NSAutomaticSpellingCorrectionEnabled = false;
        "com.apple.swipescrolldirection" = false;
        InitialKeyRepeat = 15;
        KeyRepeat = 2;
      };
    };

    keyboard = {
      enableKeyMapping = true;
      remapCapsLockToControl = true;
    };

    activationScripts.littlesnitchNixRules.text = ''
      littlesnitch_cli=${pkgs.lib.escapeShellArg littlesnitchCli}
      if [ -x "$littlesnitch_cli" ]; then
        echo "repairing Little Snitch rules for active Nix paths..."
        env \
          HOME=${pkgs.lib.escapeShellArg config.system.primaryUserHome} \
          USER=${pkgs.lib.escapeShellArg userName} \
          SUDO_USER=${pkgs.lib.escapeShellArg userName} \
          PATH="/etc/profiles/per-user/${userName}/bin:/run/current-system/sw/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
          ${pkgs.python3}/bin/python3 ${./scripts/littlesnitch-nix-rules.py} \
            --apply \
            --unresolved \
            --littlesnitch-cli "$littlesnitch_cli"
      else
        echo "Little Snitch rule repair skipped; CLI not installed."
      fi
    '';

    # nix-darwin only runs a fixed list of activation script names; custom
    # names evaluate fine but are silently dropped. Append to postActivation,
    # the same way modules/homebrew.nix wires the Widelands launcher.
    activationScripts.postActivation.text =
      pkgs.lib.mkAfter config.system.activationScripts.littlesnitchNixRules.text;
  };

  security.pam.services.sudo_local = {
    touchIdAuth = true;
    reattach = true;
  };

  users = {
    # Managing an existing user needs it in knownUsers (matched by uid); the
    # shell then points at /run/current-system/sw/bin/zsh, so login shells run
    # the Nix zsh instead of the older /bin/zsh and stop producing a second
    # compdump family.
    knownUsers = [ userName ];
    users.${userName} = {
      name = userName;
      uid = 501;
      home = "/Users/${userName}";
      shell = pkgs.zsh;
    };
  };
}

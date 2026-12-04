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

    # NSFileViewer is not a typed nix-darwin option, so it goes here. Cocoa
    # reads it when an app asks to reveal a path, which sends those apps to
    # ForkLift instead of Finder. macOS still owns the Desktop and the Dock's
    # Finder slot; neither is settable.
    defaults.CustomUserPreferences = {
      NSGlobalDomain.NSFileViewer = "com.binarynights.ForkLift";

      # Tinycast keeps one JSON string per binding under hotkey.<action>.
      # carbonKeyCode 49 is Space, carbonModifiers 256 is Carbon's cmdKey, so
      # this is Cmd+Space. Spotlight's own Cmd+Space is left alone: disabling it
      # means writing AppleSymbolicHotKeys, which replaces the whole dictionary
      # and would drop the other 21 entries. Tinycast's onboarding turns that
      # symbolic hotkey off itself on a machine where Spotlight still holds it.
      "com.abueammar.tinycast"."hotkey.togglePalette" =
        ''{"combo":{"_0":{"carbonKeyCode":49,"carbonModifiers":256}}}'';
      # Clipboard history on Cmd+Shift+V (V=9, cmd|shift=256+512); replaces
      # Maccy. Inside the palette Enter pastes the selected entry.
      "com.abueammar.tinycast"."hotkey.command:clipboard-history" =
        ''{"combo":{"_0":{"carbonKeyCode":9,"carbonModifiers":768}}}'';
    };

    keyboard = {
      enableKeyMapping = true;
      remapCapsLockToControl = true;
    };

    # postActivation because nix-darwin's activation runner only executes a
    # fixed list of script names; a custom-named activationScripts entry
    # evaluates fine and is then silently dropped. mkAfter keeps it behind
    # home-manager's user profile activation, which the PATH below needs.
    activationScripts.postActivation.text = pkgs.lib.mkAfter ''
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
  };

  security.pam.services.sudo_local = {
    touchIdAuth = true;
    reattach = true;
  };

  users = {
    # Managing an existing user needs it in knownUsers (matched by uid); the
    # shell then points at /run/current-system/sw/bin/zsh, so login shells run
    # the Nix zsh instead of the older /bin/zsh and stop producing a second
    # compdump family. uid 501 is the first local account on a Mac, which both
    # hosts are; a host with a migrated account would need this per-host.
    knownUsers = [ userName ];
    users.${userName} = {
      name = userName;
      uid = 501;
      home = "/Users/${userName}";
      shell = pkgs.zsh;
    };
  };
}

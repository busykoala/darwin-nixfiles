_:
{
  homebrew = {
    enable = true;

    onActivation = {
      # Not "zap": that would also delete app data such as the Little Snitch
      # rule database and Proton accounts.
      cleanup = "uninstall";
      # Upgrade to whatever the local brew metadata knows. autoUpdate stays off,
      # so `make rebuild` is stable; upgrades land when `make update` has run
      # `brew update` first.
      #
      # Temporarily off: the libreoffice cask pins a stale sha256 (upstream
      # re-rolled the 26.8.3 dmg), so every upgrade attempt fails the checksum
      # and aborts activation. Re-enable once this is merged:
      # https://github.com/Homebrew/homebrew-cask/pull/307871
      upgrade = false;
      extraEnv = {
        HOMEBREW_NO_ANALYTICS = "1";
        HOMEBREW_NO_ENV_HINTS = "1";
      };
    };

    masApps = {
      Amphetamine = 937984704;
      Numbers = 409203825;
      TextSniper = 1528890965;
      "Windows App" = 1295203466;
      WireGuard = 1451685025;
    };

    casks = [
      # Provides sdkmanager/avdmanager and the writable SDK root at
      # $HOMEBREW_PREFIX/share/android-commandlinetools. Nix cannot own this:
      # sdkmanager installs into its own root at runtime.
      "android-commandlinetools"
      "android-platform-tools"
      "brave-browser"
      "forklift"
      "gimp" # pkgs.gimp has no darwin in meta.platforms
      "google-drive" # Also installs the Docs/Sheets/Slides shortcut apps
      "libreoffice"
      "micro-snitch"
      "microsoft-edge"
      "orbstack"
      "proton-drive"
      "proton-mail"
      "proton-pass"
      "protonvpn"
      "shottr"
      "signal"
      # Launcher. Needs macOS >= 26; replaced raycast, which was ~414 MB for
      # one extension. Finds nix apps under ~/Applications/Home Manager Apps.
      "tinycast"
      "zoom"
    ];

    # Installed by hand and kept that way: little-snitch (root daemon plus the
    # rule database darwin.nix repairs) and displaylink (driver extension needing
    # manual approval). Both are outside Homebrew, so cleanup above ignores them
    # - but brew-installing either would make the next rebuild remove it.
  };
}

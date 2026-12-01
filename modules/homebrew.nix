{ config, lib, ... }:
{
  homebrew = {
    enable = true;

    onActivation = {
      # Not "zap": that would also delete app data such as the Little Snitch
      # rule database and Proton accounts.
      cleanup = "uninstall";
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

    brews = [
      "widelands"
    ];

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
      "raycast"
      "shottr"
      "signal"
      "zoom"
    ];

    # Installed by hand and kept that way: little-snitch (root daemon plus the
    # rule database darwin.nix repairs) and displaylink (driver extension needing
    # manual approval). Both are outside Homebrew, so cleanup above ignores them
    # - but brew-installing either would make the next rebuild remove it.
  };

  # The formula provides a binary but no app bundle for Finder or Raycast.
  system.activationScripts.widelandsLauncher.text = ''
    if [ -x ${lib.escapeShellArg "${config.homebrew.prefix}/bin/widelands"} ]; then
      echo "setting up Widelands app launcher..."
      widelands_app=/Applications/Widelands.app
      /usr/bin/install -d "$widelands_app/Contents/MacOS" "$widelands_app/Contents/Resources"
      /bin/cat > "$widelands_app/Contents/Info.plist" <<'PLIST'
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0">
    <dict>
      <key>CFBundleName</key><string>Widelands</string>
      <key>CFBundleDisplayName</key><string>Widelands</string>
      <key>CFBundleIdentifier</key><string>org.busykoala.nixfiles.widelands-launcher</string>
      <key>CFBundleExecutable</key><string>widelands</string>
      <key>CFBundlePackageType</key><string>APPL</string>
      <key>CFBundleVersion</key><string>1</string>
      <key>CFBundleIconFile</key><string>widelands.icns</string>
    </dict>
    </plist>
    PLIST
      /bin/cat > "$widelands_app/Contents/MacOS/widelands" <<'LAUNCHER'
    #!/bin/sh
    exec ${lib.escapeShellArg "${config.homebrew.prefix}/bin/widelands"} "$@"
    LAUNCHER
      /bin/chmod 644 "$widelands_app/Contents/Info.plist"
      /bin/chmod 755 "$widelands_app/Contents/MacOS/widelands"
      widelands_icon=${lib.escapeShellArg "${config.homebrew.prefix}/opt/widelands/share/widelands/data/images/logos/widelands.icns"}
      if [ -f "$widelands_icon" ]; then
        /usr/bin/install -m 644 "$widelands_icon" "$widelands_app/Contents/Resources/widelands.icns"
      fi
    fi
  '';

  system.activationScripts.postActivation.text =
    lib.mkAfter config.system.activationScripts.widelandsLauncher.text;
}

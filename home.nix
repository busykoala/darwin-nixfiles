{ pkgs, ... }:
let
  constants = import ./modules/lib/constants.nix;
  # sdkmanager treats the parent of cmdline-tools/latest as the SDK root, which
  # is where the android-commandlinetools cask unpacks.
  androidSdkRoot = "/opt/homebrew/share/android-commandlinetools";
in
{
  imports = [
    ./modules/aliases.nix
    ./modules/packages.nix
    ./modules/programs
  ];

  fonts.fontconfig.enable = true;

  home = {
    stateVersion = "25.05";

    # Trust whatever macOS trusts. The nix-provided curl/git/node/openssl
    # otherwise verify against the Mozilla-derived bundle in pkgs.cacert, which
    # has neither the roots Apple ships nor locally added ones such as the
    # SeniorNett internal CA, so intranet TLS fails there while Safari is fine.
    # Determinate Nix already maintains this keychain export for the daemon's
    # ssl-cert-file. Node reads none of the first two, hence the third.
    sessionVariables = {
      NIX_SSL_CERT_FILE = constants.keychainCert;
      SSL_CERT_FILE = constants.keychainCert;
      NODE_EXTRA_CA_CERTS = constants.keychainCert;

      # Android toolchain: JDK from Nix, SDK from the Homebrew cmdline-tools
      # cask. Gradle reads JAVA_HOME; the Android tools read ANDROID_HOME.
      JAVA_HOME = "${pkgs.temurin-bin-21}";
      ANDROID_HOME = androidSdkRoot;
      ANDROID_SDK_ROOT = androidSdkRoot; # deprecated, still read by older tools
    };

    # SDK tool directories only. These binary names exist nowhere else, so
    # prepending them shadows nothing. /opt/homebrew/bin is deliberately absent
    # here and appended in modules/programs/zsh.nix instead, so Homebrew can
    # never shadow a Nix-provided tool. platform-tools precedes the cask's adb.
    sessionPath = [
      "${androidSdkRoot}/cmdline-tools/latest/bin"
      "${androidSdkRoot}/platform-tools"
      "${androidSdkRoot}/emulator"
    ];
  };

  programs.home-manager.enable = true;
}

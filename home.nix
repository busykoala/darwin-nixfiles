{
  imports = [
    ./modules/aliases.nix
    ./modules/packages.nix
    ./modules/programs
  ];

  fonts.fontconfig.enable = true;

  home = {
    stateVersion = "25.05";
    file = { };

    # Trust whatever macOS trusts. The nix-provided curl/git/node/openssl
    # otherwise verify against the Mozilla-derived bundle in pkgs.cacert, which
    # has neither the roots Apple ships nor locally added ones such as the
    # SeniorNett internal CA, so intranet TLS fails there while Safari is fine.
    # Determinate Nix already maintains this keychain export for the daemon's
    # ssl-cert-file. Node reads none of the first two, hence the third.
    sessionVariables = {
      NIX_SSL_CERT_FILE = "/etc/nix/macos-keychain.crt";
      SSL_CERT_FILE = "/etc/nix/macos-keychain.crt";
      NODE_EXTRA_CA_CERTS = "/etc/nix/macos-keychain.crt";
    };
  };

  programs.home-manager.enable = true;
}

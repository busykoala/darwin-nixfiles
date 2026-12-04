# Values shared across module boundaries; keep each in exactly one place.
{
  # languagetool.nix runs the server here; README documents it.
  languagetoolPort = 8081;

  # Determinate Nix exports the macOS keychain here; TLS-verifying tools
  # (curl/git/node, Claude Code) all point at the same bundle.
  keychainCert = "/etc/nix/macos-keychain.crt";

  # The SeniorNett box: ssh host and WireGuard endpoint.
  seniornettHost = "37.156.46.226";
}

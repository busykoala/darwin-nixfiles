# Values shared across module boundaries; keep each in exactly one place.
{
  # languagetool.nix runs the server here; neovim.nix points ltex at it.
  languagetoolPort = 8081;
}

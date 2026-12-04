{ config, pkgs, ... }:
let
  inherit (import ../lib/constants.nix) languagetoolPort;
in
{
  # Local LanguageTool server; the browser extension talks to it directly.
  launchd.user.agents.languagetool = {
    serviceConfig = {
      Label = "org.nix-darwin.languagetool";
      ProgramArguments = [
        "${pkgs.languagetool}/bin/languagetool-server"
        "--host"
        "127.0.0.1"
        "--port"
        (toString languagetoolPort)
      ];
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = "${config.system.primaryUserHome}/Library/Logs/languagetool.log";
      StandardErrorPath = "${config.system.primaryUserHome}/Library/Logs/languagetool.err";
    };
  };
}

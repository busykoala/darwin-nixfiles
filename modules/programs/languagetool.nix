{ config, pkgs, ... }:
let
  inherit (import ../lib/constants.nix) languagetoolPort;
in
{
  home.packages = [ pkgs.languagetool ];

  launchd.agents.languagetool = {
    enable = true;
    config = {
      ProgramArguments = [
        "${pkgs.languagetool}/bin/languagetool-server"
        "--host"
        "127.0.0.1"
        "--port"
        (toString languagetoolPort)
      ];
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/languagetool.log";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/languagetool.err";
    };
  };
}

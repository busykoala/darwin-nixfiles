{ config, ... }:
{
  # Starts the engine without the GUI app: macOS keeps a permanent "Running in
  # Background" Dock tile for any app that exits leaving subordinates alive.
  # orbctl comes from the cask's binary artifact, linked at install time.
  launchd.user.agents.orbstack-engine = {
    serviceConfig = {
      Label = "org.nix-darwin.orbstack-engine";
      ProgramArguments = [ "${config.homebrew.prefix}/bin/orbctl" "start" ];
      RunAtLoad = true;
      StandardOutPath = "${config.system.primaryUserHome}/Library/Logs/orbstack-engine.log";
      StandardErrorPath = "${config.system.primaryUserHome}/Library/Logs/orbstack-engine.err";
    };
  };
}

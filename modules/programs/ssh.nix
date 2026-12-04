# sshIdentityFile is per-host (flake.nix extraSpecialArgs). No default: a
# missing arg must fail evaluation, not silently pick another host's key.
{ sshIdentityFile, ... }:
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    # Written (and rewritten) by the BeyondTrust Access Console on every
    # connection, so it cannot be managed here. Pulled in instead; ssh
    # silently ignores the Include when the file is absent.
    includes = [ "~/.ssh/beyondtrust_config" ];

    settings = {
      "*" = {
        AddKeysToAgent = "yes";
        IdentityFile = sshIdentityFile;
        UseKeychain = "yes";
      };

      rootServer = {
        HostName = "194.13.82.8";
        User = "root";
        ProxyJump = "cockpitServer";
      };

      cockpitServer = {
        HostName = "194.13.80.17";
        User = "root";
      };

      mega-server = {
        HostName = "83.150.16.45";
        User = "zords";
        IdentitiesOnly = true;
      };

      blizzard = {
        HostName = "192.168.50.162";
        User = "zords";
        ProxyJump = "mega-server";
        IdentitiesOnly = true;
      };

      turtle = {
        HostName = "192.168.50.188";
        User = "zords";
        ProxyJump = "mega-server";
        IdentitiesOnly = true;
      };

      seniornett-node-00 = {
        HostName = (import ../lib/constants.nix).seniornettHost;
        User = "ubuntu";
        IdentitiesOnly = true;
      };
    };
  };
}

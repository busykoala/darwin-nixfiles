{ pkgs }:
# The Claude Code hook scripts and the claude-tier command, packaged once. The
# home-manager module (../../claude-code.nix) wires them into the settings; the
# flake's claude-hooks check runs them against sample payloads (test.sh).
let
  script = prelude: name: runtimeInputs:
    pkgs.writeShellApplication {
      name = "claude-${name}";
      inherit runtimeInputs;
      text = prelude + builtins.readFile ./${name}.sh;
    };
  hook = script "";
  # -I: without it Python puts the script's folder, all of /nix/store, on its
  # import path and lists it on every call.
  pythonScript = name: file:
    pkgs.writeShellApplication {
      inherit name;
      text = ''
        exec ${pkgs.python3}/bin/python3 -I ${file} "$@"
      '';
    };
  # Scripts that read a repository's untracked Claude files need main_root.
  repoLib = builtins.readFile ./lib.sh;
in
rec {
  formatFile = hook "format-file" (with pkgs; [
    coreutils
    gnugrep
    nixpkgs-fmt
    opentofu
    ruff
    shellcheck
  ]);

  sizeGate = script repoLib "size-gate" (with pkgs; [ coreutils git ]);

  postEdit = hook "post-edit" [ pkgs.jq formatFile sizeGate ];

  stopCheck = script repoLib "stop-check" (with pkgs; [
    coreutils
    findutils
    git
    gnugrep
    jq
  ]);

  statusline = hook "statusline" (with pkgs; [ coreutils git jq ]);

  requireSummary = hook "require-summary" [ pkgs.jq ];

  rmGuard = pythonScript "claude-rm-guard" ./rm-guard.py;

  # Both the command and, as `pentest-scope guard`, the hook.
  pentestScope = pythonScript "pentest-scope" ./pentest-scope.py;

  tier = pkgs.writeShellApplication {
    name = "claude-tier";
    runtimeInputs = with pkgs; [ coreutils gawk git jq ];
    text = repoLib + builtins.readFile ../bin/claude-tier.sh;
  };
}

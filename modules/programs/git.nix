{ config, ... }:
let
  colors = import ../lib/colors.nix;
in
{
  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      features = "tokyo-night";
      navigate = true;
      line-numbers = true;
      side-by-side = true;
      "tokyo-night" = {
        dark = true;
        file-style = "bold ${colors.blue}";
        hunk-header-style = "omit";
        line-numbers-left-style = colors.comment;
        line-numbers-minus-style = colors.red;
        line-numbers-plus-style = colors.green;
        line-numbers-right-style = colors.comment;
        minus-emph-style = "syntax ${colors.diff.minusEmphBg}";
        minus-style = "syntax ${colors.diff.minusBg}";
        plus-emph-style = "syntax ${colors.diff.plusEmphBg}";
        plus-style = "syntax ${colors.diff.plusBg}";
        side-by-side = true;
        zero-style = "syntax";
      };
    };
  };

  programs.git = {
    enable = true;
    ignores = [
      ".idea"
      ".DS_Store"
      "*.swp"
      "*.swo"
      "nohup.out"
      "tags"
      "tags.lock"
      "tags.temp"
      ".direnv"
      # Personal Claude Code memory files: never commit them.
      "CLAUDE.md"
      "CLAUDE.local.md"
    ];
    settings = {
      user.email = "matthias@busykoala.io";
      user.name = "Matthias Osswald";
      core = {
        editor = "nvim";
        whitespace = "fix,-indent-with-non-tab,trailing-space,cr-at-eol";
      };
      # delta only stands in as the pager; it cannot resolve conflicts.
      merge.tool = "codediff";
      "mergetool \"codediff\"".cmd =
        "nvim \"$MERGED\" -c \"CodeDiff --exit-on-close merge \\\"$MERGED\\\"\"";
      format.pretty = "%C(blue)%h%Creset %s %C(green)%d%Creset [%C(red)%an%Creset, %C(cyan)%cr%Creset] %C(bold reverse)%N%Creset";
      branch.autosetuprebase = "always";
      gpg.program = "${config.home.profileDirectory}/bin/gpg";
      commit.gpgSign = true;
    };
    lfs.enable = true;
  };
}

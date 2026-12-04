_:
let
  colors = import ../lib/colors.nix;
in
{
  programs = {
    starship = {
      enable = true;
      enableZshIntegration = true;
      settings = {
        add_newline = false;
        format = "$directory$git_branch$git_status$kubernetes$nix_shell$nodejs$golang$python$terraform$cmd_duration$character";
        palette = "tokyo-night";

        palettes."tokyo-night" = {
          inherit (colors) blue cyan fg green orange purple red yellow;
        };

        character = {
          success_symbol = "[❯](bold green)";
          error_symbol = "[❯](bold red)";
          vimcmd_symbol = "[❮](bold purple)";
        };

        cmd_duration = {
          format = "[$duration]($style) ";
          min_time = 1000;
          style = "yellow";
        };

        directory = {
          format = "[$path]($style)[$read_only]($read_only_style) ";
          read_only = " ";
          style = "bold blue";
          truncation_length = 4;
        };

        git_branch = {
          format = "[$symbol$branch]($style) ";
          style = "purple";
          symbol = " ";
        };

        git_status = {
          format = "([$all_status$ahead_behind]($style) )";
          style = "red";
        };

        golang = {
          format = "[$symbol($version)]($style) ";
          style = "cyan";
        };

        kubernetes = {
          disabled = false;
          format = "[$symbol$context $namespace]($style) ";
          style = "cyan";
          symbol = "⎈ ";
        };

        nix_shell = {
          format = "[$symbol$state]($style) ";
          style = "blue";
          symbol = " ";
        };

        nodejs = {
          format = "[$symbol($version)]($style) ";
          style = "green";
        };

        python = {
          format = "[$symbol$pyenv_prefix$version $virtualenv]($style) ";
          style = "yellow";
        };

        terraform = {
          format = "[$symbol$workspace]($style) ";
          style = "purple";
        };
      };
    };

    # No framework: autosuggestions, highlighting and the prompt are their own
    # modules, z is zoxide, and what oh-my-zsh used to add is the handful of
    # lines below. Its "z" plugin also shadowed zoxide's z entirely.
    zsh = {
      enable = true;
      enableCompletion = true;
      autosuggestion.enable = true;
      syntaxHighlighting.enable = true;
      defaultKeymap = "viins";
      history = {
        size = 50000;
        save = 50000;
        ignoreDups = true;
        share = true;
      };
      initContent = ''
        # Arrow-navigable completion menu, case-insensitive like oh-my-zsh.
        zstyle ':completion:*' menu select
        zstyle ':completion:*' matcher-list 'm:{a-zA-Z-_}={A-Za-z_-}' 'r:|=*' 'l:|=* r:|=*'

        # Colored man pages (bold/underline rendered in theme colors).
        export LESS_TERMCAP_mb=$'\e[1;31m'
        export LESS_TERMCAP_md=$'\e[1;34m'
        export LESS_TERMCAP_me=$'\e[0m'
        export LESS_TERMCAP_se=$'\e[0m'
        export LESS_TERMCAP_so=$'\e[1;33m'
        export LESS_TERMCAP_ue=$'\e[0m'
        export LESS_TERMCAP_us=$'\e[4;35m'

        if [ -f "$HOME/.orbstack/shell/init.zsh" ]; then
          source "$HOME/.orbstack/shell/init.zsh"
        fi

        if [ -d "/Applications/Little Snitch.app/Contents/Components" ]; then
          export PATH="/Applications/Little Snitch.app/Contents/Components:$PATH"
        fi

        # Homebrew shims (sdkmanager, avdmanager, apkanalyzer). Appended, never
        # prepended, so Nix-provided tools keep priority.
        if [ -d /opt/homebrew/bin ]; then
          export PATH="$PATH:/opt/homebrew/bin"
        fi
      '';
    };
  };
}

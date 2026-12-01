{ pkgs, ... }:
let
  colors = import ../lib/colors.nix;
  statusRight = pkgs.replaceVars ../../assets/tmux-status-right.sh {
    inherit (colors) bg bgDark bgHighlight border blue cyan green yellow red fg;
  };
in
{
  programs.tmux = {
    enable = true;
    escapeTime = 10;
    terminal = "tmux-256color";

    extraConfig = ''
      # Let Claude Code / kitty desktop notifications (OSC 99) through tmux.
      set -g allow-passthrough on

      ##### Theme: Tokyo Night #####
      set-option -g status-style "bg=${colors.bg},fg=${colors.fgDim}"
      set-option -g status-left-style "bg=${colors.bg},fg=${colors.fgDim}"
      set-option -g status-right-style "bg=${colors.bg},fg=${colors.fgDim}"
      set-option -g message-style "bg=${colors.bgDark},fg=${colors.blue}"
      set-option -g message-command-style "bg=${colors.bgDark},fg=${colors.blue}"
      set-option -g pane-border-style "fg=${colors.border}"
      set-option -g pane-active-border-style "fg=${colors.blue}"
      set-option -g mode-style "bg=${colors.blue},fg=${colors.bg}"
      set-option -g window-status-separator ""
      set-option -g window-status-style "bg=${colors.bg},fg=${colors.comment}"
      set-option -g window-status-current-style "bg=${colors.blue},fg=${colors.bg},bold"
      set-option -g window-status-format "#[fg=${colors.comment},bg=${colors.bg}]  #I:#W  "
      set-option -g window-status-current-format "#[fg=${colors.bg},bg=${colors.blue},bold] #I:#W #[fg=${colors.blue},bg=${colors.bg},nobold]"

      ##### Status Bar Layout #####
      set-option -g status "on"
      set-option -g status-position "bottom"
      set-option -g status-justify "left"
      set-option -g status-left-length 160
      set-option -g status-right-length 220
      set -g status-interval 5

      # Left: session, window:pane and active tmux states.
      set-option -g status-left "#[fg=${colors.bg},bg=${colors.blue},bold]  #S #[fg=${colors.blue},bg=${colors.bgDark},nobold]#[fg=${colors.fg},bg=${colors.bgDark},bold] #I:#P #[fg=${colors.bgDark},bg=${colors.bg},nobold]#{?window_zoomed_flag,#[fg=${colors.bg}]#[bg=${colors.purple}]#[bold] ZOOM #[fg=${colors.purple}]#[bg=${colors.bg}]#[nobold],}#{?pane_synchronized,#[fg=${colors.bg}]#[bg=${colors.yellow}]#[bold] SYNC #[fg=${colors.yellow}]#[bg=${colors.bg}]#[nobold],}#{?client_prefix,#[fg=${colors.bg}]#[bg=${colors.red}]#[bold] PREFIX #[fg=${colors.red}]#[bg=${colors.bg}]#[nobold],} "

      # Right: local/remote identity, VPN, Kubernetes, battery and time.
      set-option -g status-right "#(${pkgs.bash}/bin/bash ${statusRight} #{pane_pid})"

      ##### Key Bindings #####
      unbind C-b
      set-option -g prefix C-a
      bind-key C-a send-prefix
      bind | split-window -h
      bind - split-window -v
      unbind '"'
      unbind %

      ##### Behavior #####
      set -g mouse on
      set-option -g allow-rename off
      setw -g mode-keys vi
      set -g base-index 1
      set -g pane-base-index 1
      setw -g history-limit 4000000
      set-option -g renumber-windows on
      set-window-option -g pane-base-index 1
    '';
  };
}

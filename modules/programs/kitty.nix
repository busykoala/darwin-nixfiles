{ config, ... }:
let
  colors = import ../lib/colors.nix;
  backgroundImage = ../../assets/tokyo-night-cyberpunk.png;
in
{
  programs.kitty = {
    enable = true;

    font = {
      name = "FiraCode Nerd Font Mono";
      size = 13;
    };

    settings = {
      scrollback_lines = 100000;
      update_check_interval = 0;
      disable_ligatures = "never";
      window_padding_width = 8;
      background_opacity = "1.0";
      dynamic_background_opacity = false;
      macos_option_as_alt = "both";
      tab_bar_style = "powerline";
      tab_powerline_style = "slanted";
      active_tab_background = colors.blue;
      active_tab_foreground = colors.bg;
      inactive_tab_background = colors.bgDark;
      inactive_tab_foreground = colors.fgDim;

      background_image = "${backgroundImage}";
      background_image_layout = "scaled";
      background_image_opacity = "0.14";

      background = colors.bg;
      foreground = colors.fg;
      cursor = colors.fg;
      selection_background = colors.selection;
      selection_foreground = colors.fg;

      color0 = colors.black;
      color1 = colors.red;
      color2 = colors.green;
      color3 = colors.yellow;
      color4 = colors.blue;
      color5 = colors.purple;
      color6 = colors.cyan;
      color7 = colors.fgDim;

      color8 = colors.bgHighlight;
      color9 = colors.red;
      color10 = colors.green;
      color11 = colors.yellow;
      color12 = colors.blue;
      color13 = colors.purple;
      color14 = colors.cyan;
      color15 = colors.fg;
    };

    # Advanced config goes here
    extraConfig = ''
      modify_font cell_height 83%
      modify_font baseline 2
      startup_session full
      confirm_os_window_close 0
      shell ${config.programs.tmux.package}/bin/tmux new-session -A -D -s main
    '';
  };
}

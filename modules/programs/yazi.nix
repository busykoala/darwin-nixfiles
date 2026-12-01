let
  colors = import ../lib/colors.nix;
in
{
  programs.yazi = {
    enable = true;
    enableZshIntegration = true;
    shellWrapperName = "yy";

    theme = {
      mgr = {
        cwd = { fg = colors.cyan; };
        border = { fg = colors.border; };
        preview_border = { fg = colors.blue; };
        title = { fg = colors.purple; };
        highlight = { fg = colors.red; };
      };

      status = {
        separator_opened = { fg = colors.blue; };
        separator_closed = { fg = colors.bgHighlight; };
        mode_normal = { fg = colors.green; };
        mode_select = { fg = colors.yellow; };
        mode_visual = { fg = colors.purple; };
        mode_shell = { fg = colors.cyan; };
        progress_label = { inherit (colors) fg; };
        progress_bar = { fg = colors.blue; };
      };

      input = {
        border = { fg = colors.blue; };
        title = { fg = colors.purple; };
        value = { inherit (colors) fg; };
        selected = { fg = colors.orange; };
      };

      select = {
        border = { fg = colors.blue; };
        active = { fg = colors.green; };
        inactive = { fg = colors.comment; };
      };

      filetype = {
        rules = [
          { fg = colors.cyan; mime = "text/*"; }
          { fg = colors.red; mime = "image/*"; }
          { fg = colors.yellow; mime = "video/*"; }
          { fg = colors.purple; mime = "audio/*"; }
          { fg = colors.red; mime = "application/zip"; }
          { fg = colors.orange; mime = "application/gzip"; }
          { fg = colors.cyan; mime = "application/bzip"; }
          { fg = colors.green; mime = "application/json"; }
        ];
      };
    };
  };
}

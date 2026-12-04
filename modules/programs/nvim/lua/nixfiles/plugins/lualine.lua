require("lualine").setup({
  options = {
    component_separators = { left = " ", right = " " },
    section_separators = { left = "", right = "" },
  },
  sections = {
    lualine_a = { { "mode", icon = "" } },
    lualine_b = { "branch", "diff" },
    lualine_c = {
      {
        "filename",
        file_status = true,
        newfile_status = true,
        path = 1,
        symbols = {
          modified = " ●",
          newfile = " 󰎔",
          readonly = " ",
          unnamed = "[scratch]",
        },
      },
    },
    lualine_x = { "diagnostics", "encoding", "filetype" },
  },
  extensions = { "oil", "quickfix", "trouble" },
})

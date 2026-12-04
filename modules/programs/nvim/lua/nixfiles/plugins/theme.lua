-- Palette comes from modules/lib/colors.nix via vim.g.nixfiles_colors
-- (set in neovim.nix), so Tokyo Night is defined exactly once.
local colors = vim.g.nixfiles_colors

require("tokyonight").setup({
  style = "storm",
  styles = {
    keywords = { italic = false },
  },
})

vim.cmd.colorscheme("tokyonight-storm")

local group = vim.api.nvim_create_augroup("nixfiles-theme", { clear = true })

local function apply_highlights()
  vim.api.nvim_set_hl(0, "WinBar", { fg = colors.fg, bg = colors.bg })
  vim.api.nvim_set_hl(0, "WinBarNC", { fg = colors.comment, bg = colors.bg })
end

apply_highlights()
vim.api.nvim_create_autocmd("ColorScheme", {
  group = group,
  callback = apply_highlights,
})

vim.diagnostic.config({
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "●",
      [vim.diagnostic.severity.WARN] = "●",
      [vim.diagnostic.severity.INFO] = "●",
      [vim.diagnostic.severity.HINT] = "●",
    },
  },
  underline = true,
  update_in_insert = false,
  virtual_text = {
    prefix = "●",
    severity = { min = vim.diagnostic.severity.WARN },
    spacing = 2,
  },
})

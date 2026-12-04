vim.g.mapleader = ","
vim.g.maplocalleader = ","

local opt = vim.opt

opt.clipboard:append("unnamedplus")
opt.cursorline = true
opt.fillchars = { eob = " " }
opt.iskeyword:append("-")
opt.laststatus = 3
opt.list = true
opt.listchars = {
  eol = "↵",
  nbsp = "␣",
  tab = ">-",
  trail = "·",
}
opt.number = true
opt.numberwidth = 5
opt.signcolumn = "yes:1"

vim.filetype.add({
  extension = {
    j2 = "jinja",
    jinja = "jinja",
    jinja2 = "jinja",
    mjs = "javascript",
    tf = "terraform",
    tfvars = "terraform",
  },
  pattern = {
    [".*/playbooks/.*%.ya?ml"] = "yaml.ansible",
    [".*/roles/.*/.*%.ya?ml"] = "yaml.ansible",
  },
})

-- Flag stray non-ASCII bytes. Guarded per window: matchadd is cumulative and
-- an unguarded BufWinEnter stacks a new match on every buffer switch.
vim.api.nvim_create_autocmd("BufWinEnter", {
  group = vim.api.nvim_create_augroup("nixfiles-nonascii", { clear = true }),
  callback = function()
    if not vim.w.matchnonascii then
      vim.w.matchnonascii = vim.fn.matchadd("ErrorMsg", "[\\x7f-\\xff]", -1)
    end
  end,
})

-- Native gc/gcc (Neovim >= 0.10) behind both terminal encodings of Ctrl-/.
-- remap is required: gcc is itself a mapping.
local comment = { remap = true, desc = "Toggle comment" }
vim.keymap.set("n", "<C-/>", "gcc", comment)
vim.keymap.set("n", "<C-_>", "gcc", comment)
vim.keymap.set("x", "<C-/>", "gc", comment)
vim.keymap.set("x", "<C-_>", "gc", comment)

local gitsigns = require("gitsigns")

gitsigns.setup({
  current_line_blame = true,
  signs = {
    add = { text = "▎" },
    change = { text = "▎" },
    changedelete = { text = "▎" },
    delete = { text = "▁" },
    topdelete = { text = "▔" },
    untracked = { text = "┆" },
  },
})

-- Signs, blame and hunk motion only. Staging belongs to Neogit and the codediff
-- explorer so there is exactly one place to do it.
vim.keymap.set("n", "]h", function() gitsigns.nav_hunk("next") end, { desc = "Next hunk" })
vim.keymap.set("n", "[h", function() gitsigns.nav_hunk("prev") end, { desc = "Previous hunk" })
vim.keymap.set("n", "<leader>gp", gitsigns.preview_hunk, { desc = "Preview hunk" })

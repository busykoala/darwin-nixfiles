require("codediff").setup({
  diff = {
    compute_moves = true,
    cycle_hunks_across_files = true,
    cycle_next_file = false,
  },
  explorer = {
    view_mode = "tree",
    width = 45,
    line_stats = { enabled = true, count_untracked = true },
  },
  history = { position = "left", width = 45, view_mode = "tree" },
  -- Only toggle_explorer needs moving: its default is <leader>b, the buffers picker.
  keymaps = { view = { toggle_explorer = "<leader>E" } },
})

vim.keymap.set("n", "<leader>gd", "<cmd>CodeDiff<CR>", { desc = "Uncommitted changes" })
vim.keymap.set("n", "<leader>gb", "<cmd>CodeDiff main...<CR>", { desc = "Branch changes" })
vim.keymap.set("n", "<leader>gh", "<cmd>CodeDiff history<CR>", { desc = "Repo history" })

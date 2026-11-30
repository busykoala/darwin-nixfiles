require("neogit").setup({
  integrations = {
    codediff = true,
    snacks = true,
  },
})

vim.keymap.set("n", "<leader>gg", "<cmd>Neogit<CR>", { desc = "Neogit" })

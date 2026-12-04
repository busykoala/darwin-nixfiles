local lint = require("lint")

lint.linters_by_ft = {
  dockerfile = { "hadolint" },
  markdown = { "markdownlint-cli2" },
  sh = { "shellcheck" },
  terraform = { "tflint" },
  yaml = { "yamllint" },
  ["yaml.ansible"] = { "ansible_lint", "yamllint" },
}

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
  group = vim.api.nvim_create_augroup("nixfiles-lint", { clear = true }),
  callback = function()
    lint.try_lint()
  end,
})

vim.keymap.set("n", "<leader>cl", function()
  lint.try_lint()
end, { desc = "Lint current buffer" })

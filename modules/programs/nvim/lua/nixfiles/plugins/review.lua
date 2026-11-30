-- Push the exported review straight into the running Claude terminal instead of
-- the clipboard. review.nvim reports the delivery itself, so only the surprising
-- case (no terminal) is announced here.
local function send_to_claude(markdown)
  local function to_clipboard(message, level)
    vim.fn.setreg("+", markdown)
    vim.notify(message .. "; review copied to clipboard", level)
  end

  local ok, terminal = pcall(require, "claudecode.terminal")
  local bufnr = ok and terminal.get_active_terminal_bufnr()
  if not bufnr then
    return to_clipboard("No Claude terminal open", vim.log.levels.WARN)
  end

  -- get_active_terminal_bufnr promises identity, not a writable channel, so a
  -- bufnr without one means claudecode changed under us. Say that, rather than
  -- blaming a missing terminal the user can see is right there.
  local channel = vim.bo[bufnr].channel
  if not channel or channel == 0 then
    return to_clipboard("Claude terminal has no channel (claudecode API changed?)", vim.log.levels.ERROR)
  end

  -- Without stripping the trailing newline the prompt submits immediately,
  -- leaving no chance to add anything before sending.
  local text = markdown:gsub("\n+$", "")
  vim.fn.chansend(channel, text)
end

require("review").setup({
  export = { clipboard = false, on_export = send_to_claude },
  -- "S" exports to sidekick.nvim, which is not installed.
  keymaps = { send_sidekick = false },
})

vim.keymap.set("n", "<leader>rr", "<cmd>Review<CR>", { desc = "Review working tree" })
vim.keymap.set("n", "<leader>rb", "<cmd>Review branch<CR>", { desc = "Review branch" })
vim.keymap.set("n", "<leader>rc", "<cmd>Review commits<CR>", { desc = "Review commits" })
vim.keymap.set("n", "<leader>rx", "<cmd>Review export<CR>", { desc = "Send review to Claude" })

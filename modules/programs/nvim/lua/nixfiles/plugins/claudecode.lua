-- Claude Code in Neovim (coder/claudecode.nvim).
--
-- The plugin runs the same WebSocket/MCP "IDE" server the VS Code extension
-- uses, so the Claude CLI sees the current selection, open buffers and LSP
-- diagnostics, and proposes edits as native Neovim diffs.
--
-- Reviewing a proposed edit (opens as a vertical diff):
--   :w  or <leader>aa  accept (you may edit the proposal before accepting)
--   :q  or <leader>ad  reject
-- Overview of everything changed so far: <leader>gd (CodeDiff), annotated
-- review via <leader>rr, hunks via gitsigns, staging via Neogit.

require("claudecode").setup({
  auto_start = true,
  log_level = "warn",
  track_selection = true,
  focus_after_send = false,
  terminal_cmd = vim.g.nixfiles_claude_cmd or "claude",
  diff_opts = {
    layout = "vertical",
    open_in_new_tab = false,
    keep_terminal_focus = false,
    on_new_file_reject = "close_window",
  },
  terminal = {
    provider = "snacks",
    split_side = "right",
    split_width_percentage = 0.38,
    auto_close = true,
    git_repo_cwd = true,
    snacks_win_opts = {
      border = "none",
      wo = {
        signcolumn = "no",
        winbar = " 󰚩  Claude",
        winhighlight = table.concat({
          "Normal:Normal",
          "NormalNC:Normal",
          "WinBar:NixfilesWinbarPath",
          "WinBarNC:NixfilesWinbarPath",
          "SignColumn:Normal",
        }, ","),
      },
    },
  },
})

local map = vim.keymap.set

-- Session
map("n", "<leader>ac", "<cmd>ClaudeCode<CR>", { desc = "Toggle Claude" })
map("n", "<leader>af", "<cmd>ClaudeCodeFocus<CR>", { desc = "Focus Claude" })
map("n", "<leader>ar", "<cmd>ClaudeCode --resume<CR>", { desc = "Resume Claude session" })
map("n", "<leader>aC", "<cmd>ClaudeCode --continue<CR>", { desc = "Continue last Claude session" })
map("n", "<leader>am", "<cmd>ClaudeCodeSelectModel<CR>", { desc = "Select Claude model" })

-- Context
map("n", "<leader>ab", "<cmd>ClaudeCodeAdd %<CR>", { desc = "Add buffer to Claude" })
map("v", "<leader>as", "<cmd>ClaudeCodeSend<CR>", { desc = "Send selection to Claude" })
map("n", "<leader>as", "<cmd>ClaudeCodeTreeAdd<CR>", { desc = "Add file (oil) to Claude" })

-- Diff review
map("n", "<leader>aa", "<cmd>ClaudeCodeDiffAccept<CR>", { desc = "Accept Claude diff" })
map("n", "<leader>ad", "<cmd>ClaudeCodeDiffDeny<CR>", { desc = "Reject Claude diff" })

-- Inside the Claude terminal, keys go to Claude, so window keys need terminal
-- mappings: <C-]> jumps back to the previous window, and
-- <C-w> + arrow/hjkl moves between splits like in any other window.
-- A lone <C-w> (delete word in Claude) is sent after 'timeoutlen'.
vim.api.nvim_create_autocmd("TermOpen", {
  pattern = "term://*",
  callback = function(ev)
    if not vim.api.nvim_buf_get_name(ev.buf):match("claude") then
      return
    end
    local opts = { buffer = ev.buf }
    map("t", "<C-]>", [[<C-\><C-n><C-w>p]], vim.tbl_extend("force", opts, { desc = "Leave Claude terminal" }))
    for _, key in ipairs({ "h", "j", "k", "l", "<Left>", "<Down>", "<Up>", "<Right>" }) do
      map("t", "<C-w>" .. key, [[<C-\><C-n><C-w>]] .. key, vim.tbl_extend("force", opts, { desc = "Window " .. key }))
    end
  end,
})

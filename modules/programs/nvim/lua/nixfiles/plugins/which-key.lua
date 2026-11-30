local wk = require("which-key")

wk.setup({
  delay = 350,
  preset = "modern",
})

wk.add({
  { "<leader>a", group = "claude" },
  { "<leader>c", group = "code" },
  { "<leader>f", group = "find" },
  { "<leader>g", group = "git" },
  { "<leader>i", group = "images" },
  { "<leader>n", group = "notifications" },
  { "<leader>r", group = "review" },
  { "<leader>s", group = "search" },
  { "<leader>t", group = "terminal" },
  { "<leader>u", group = "ui toggles" },
  { "<leader>ui", desc = "Toggle indent guides" },
  { "<leader>x", group = "diagnostics" },
})

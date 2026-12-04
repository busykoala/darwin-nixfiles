local has_blink, blink = pcall(require, "blink.cmp")
local capabilities = vim.lsp.protocol.make_client_capabilities()

if has_blink then
  capabilities = blink.get_lsp_capabilities(capabilities)
end

local schemastore = require("schemastore")
local servers = {
  basedpyright = {},
  dockerls = {},
  gopls = {},
  jinja_lsp = {},
  lua_ls = {
    settings = {
      Lua = {
        diagnostics = { globals = { "vim", "Snacks" } },
        workspace = { checkThirdParty = false },
      },
    },
  },
  marksman = {},
  nil_ls = {},
  ruff = {},
  taplo = {},
  terraformls = {
    -- Everything else in this stack is OpenTofu; the LS defaults to `terraform`.
    init_options = { terraformExecPath = vim.fn.exepath("tofu") },
  },
  ts_ls = {},
  yamlls = {
    settings = {
      yaml = {
        schemaStore = {
          enable = false,
          url = "",
        },
        schemas = schemastore.yaml.schemas(),
        validate = true,
      },
    },
  },
}

for server, config in pairs(servers) do
  config.capabilities = vim.tbl_deep_extend("force", {}, capabilities, config.capabilities or {})
  vim.lsp.config(server, config)
  vim.lsp.enable(server)
end

-- Neovim 0.11+ ships grr/gri/gra/grn/grt/gO/K natively; only the two
-- shorthands below add anything. A bare `gr` map would shadow that whole family.
vim.keymap.set("n", "gd", vim.lsp.buf.definition, { desc = "Go to definition" })
vim.keymap.set("n", "gy", vim.lsp.buf.type_definition, { desc = "Go to type definition" })
vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "Code action" })
vim.keymap.set("n", "<leader>cr", vim.lsp.buf.rename, { desc = "Rename" })

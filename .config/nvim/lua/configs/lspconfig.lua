-- load defaults i.e lua_lsp
require("nvchad.configs.lspconfig").defaults()

-- EXAMPLE
local servers = {
  "clangd",
  "cssls",
  "eslint",
  "gopls",
  "html",
  "jsonls",
  "basedpyright",
  "tailwindcss",
  "ts_ls",
}
local nvlsp = require "nvchad.configs.lspconfig"
local on_attach = nvlsp.on_attach
local capabilities = nvlsp.capabilities
local on_init = nvlsp.on_init

-- Create custom on_attach for ts_ls with OrganizeImports command
local function ts_on_attach(client, bufnr)
  on_attach(client, bufnr)

  -- Add OrganizeImports command for TypeScript
  vim.api.nvim_buf_create_user_command(bufnr, "OrganizeImports", function()
    local params = {
      command = "_typescript.organizeImports",
      arguments = { vim.api.nvim_buf_get_name(0) },
    }
    client:exec_cmd(params)
  end, { desc = "Organize Imports" })
end

-- Configure ts_ls
vim.lsp.config.ts_ls = {
  cmd = { "typescript-language-server", "--stdio" },
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  root_markers = { "package.json", "tsconfig.json", "jsconfig.json" },
  on_attach = ts_on_attach,
  capabilities = capabilities,
  init_options = {
    preferences = {
      disableSuggestions = true,
    },
  },
}

-- Configure clangd
vim.lsp.config.clangd = {
  cmd = { "clangd", "--offset-encoding=utf-16" },
  filetypes = { "c", "cpp", "objc", "objcpp" },
  root_markers = { ".clangd", "compile_commands.json", ".git" },
  on_attach = on_attach,
  capabilities = capabilities,
}

vim.lsp.config.basedpyright = {
  cmd = { "basedpyright-langserver", "--stdio" },
  filetypes = { "python" }, -- "py" is not a valid filetype
  root_markers = { "pyproject.toml", "setup.py", "setup.cfg", ".git", "uv.lock" },
  on_attach = on_attach,
  capabilities = capabilities,
  -- settings = {
  --   basedpyright = {
  --     analysis = {
  --       diagnosticMode = "openFilesOnly",
  --       typeCheckingMode = "basic", -- "off" | "basic" | "standard" | "strict" | "all"
  --       inlayHints = {
  --         callArgumentNames = true,
  --       },
  --     },
  --   },
  -- },
}

-- Configure other servers
for _, lsp in ipairs { "cssls", "eslint", "gopls", "html", "jsonls", "tailwindcss" } do
  vim.lsp.config[lsp] = {
    on_attach = on_attach,
    on_init = on_init,
    capabilities = capabilities,
  }
end

-- Enable LSP for the configured servers
vim.lsp.enable(servers)

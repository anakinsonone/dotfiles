local options = {
  formatters_by_ft = {
    lua = { "stylua" },
    javascript = { "prettierd" },
    javascriptreact = { "prettierd" },
    typescript = { "prettierd" },
    typescriptreact = { "prettierd" },
    c = { "clang_format" },
    cpp = { "clang_format" },
    go = { "gofmt" },
    python = { "ruff_format" },
    html = { "prettierd" },
    css = { "prettierd" },
  },
}

return options

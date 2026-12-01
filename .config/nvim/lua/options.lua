require "nvchad.options"

local api = vim.api
local opt = vim.opt
local autocmd = vim.api.nvim_create_autocmd

vim.diagnostic.config {
  float = {
    border = "rounded",
    source = true,
  },
  virtual_text = false,
  signs = true,
  underline = true,
  update_in_insert = false,
  severity_sort = true,
}

opt.cursorlineopt = "both" -- to enable cursorline!
opt.cursorline = true
api.nvim_set_hl(0, "CursorLineNr", { fg = "#FF9E64" })

-- Enable folding
opt.foldmethod = "expr"
opt.foldexpr = "nvim_treesitter#foldexpr()"
opt.foldenable = false

-- Reload buffer when file changes on disk
opt.autoread = true
api.nvim_command "autocmd CursorHold * checktime"

-- Set line number by default
opt.nu = true
opt.rnu = true

-- set default tab to 2
opt.tabstop = 2
opt.softtabstop = 2
opt.shiftwidth = 2
opt.expandtab = true

opt.smartindent = true

-- highligh search
opt.hlsearch = false
opt.incsearch = true

opt.scrolloff = 8
opt.colorcolumn = "120"
opt.winborder = "rounded"

-- list characters
-- opt.list = true
-- opt.listchars = { tab = "» ", trail = "·", nbsp = "␣", eol = "󱞥" }

-- Highlight when yanking text
autocmd("TextYankPost", {
  desc = "Highlight when yanking (copying) text",
  group = vim.api.nvim_create_augroup("highlight-yank", { clear = true }),
  callback = function()
    vim.highlight.on_yank()
  end,
})

vim.api.nvim_create_autocmd("BufDelete", {
  callback = function()
    local bufs = vim.t.bufs
    if #bufs == 1 and vim.api.nvim_buf_get_name(bufs[1]) == "" then
      vim.cmd "Nvdash"
    end
  end,
})

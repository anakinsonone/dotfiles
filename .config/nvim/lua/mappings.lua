require "nvchad.mappings"

-- add yours here

local map = vim.keymap.set

local function compile_and_run_c()
  -- Get the full path of the current buffer
  local current_file = vim.fn.expand "%:p"
  local directory_path = vim.fn.expand "%:p:h"
  local file_name = vim.fn.expand "%:t:r" -- Extract file name without extension

  -- Compile the C program
  local compile_command = "gcc " .. current_file .. " -o " .. directory_path .. "/" .. file_name
  os.execute(compile_command)

  -- Run the compiled program with input from input.txt and output to output.txt
  local run_command = directory_path
    .. "/"
    .. file_name
    .. " < "
    .. directory_path
    .. "/input.txt > "
    .. directory_path
    .. "/output.txt"
  os.execute(run_command)
end

local function compile_and_run_cpp()
  -- Get the full path of the current buffer
  local current_file = vim.fn.expand "%:p"
  local directory_path = vim.fn.expand "%:p:h"
  local file_name = vim.fn.expand "%:t:r" -- Extract file name without extension

  -- Compile the C++ program
  local compile_command = "g++ " .. current_file .. " -o " .. directory_path .. "/" .. file_name
  os.execute(compile_command)

  -- Run the compiled program with input from input.txt and output to output.txt
  local run_command = directory_path
    .. "/"
    .. file_name
    .. " < "
    .. directory_path
    .. "/input.txt > "
    .. directory_path
    .. "/output.txt"
  os.execute(run_command)
end

local function compile_and_run_java()
  -- Get the full path of the current buffer
  local current_file = vim.fn.expand "%:p"
  local directory_path = vim.fn.expand "%:p:h"
  local file_name = vim.fn.expand "%:t:r" -- Extract file name without extension

  -- Compile the Java program
  local compile_command = "javac " .. current_file
  os.execute(compile_command)

  -- Run the compiled program with input from input.txt and output to output.txt
  local run_command = "java -classpath "
    .. directory_path
    .. " "
    .. file_name
    .. " < "
    .. directory_path
    .. "/input.txt > "
    .. directory_path
    .. "/output.txt"
  os.execute(run_command)
end

-- normal mode
-- map("n", ";", ":", { desc = "CMD enter command mode" })
map("n", "<C-h>", "<cmd> TmuxNavigateLeft<CR>", { desc = "window left" })
map("n", "<C-l>", "<cmd> TmuxNavigateRight<CR>", { desc = "window right" })
map("n", "<C-j>", "<cmd> TmuxNavigateDown<CR>", { desc = "window down" })
map("n", "<C-k>", "<cmd> TmuxNavigateUp<CR>", { desc = "window up" })
map("n", "<F4>", compile_and_run_c, { desc = "Compile & Run C" })
map("n", "<F5>", compile_and_run_cpp, { desc = "Compile & Run C++" })
map("n", "<F6>", compile_and_run_java, { desc = "Compile & Run Java" })
map("n", "n", "nzzzv", { desc = "Keep search term in middle" })
map("n", "N", "Nzzzv", { desc = "Keep search term in middle" })

-- insert mode
map("i", "jk", "<ESC>")

-- map({ "n", "i", "v" }, "<C-s>", "<cmd> w <cr>")
-- visual mode

map("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move Selection Down" })
map("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move Selection Up" })

-- nvim-dap (<leader>dt / <leader>dT / <leader>dn are taken by gitsigns diff and noice)
local function dap_map(lhs, fn, desc)
  map("n", lhs, fn, { desc = "Debug " .. desc, nowait = true })
end
dap_map("<leader>db", function() require("dap").toggle_breakpoint() end, "toggle breakpoint")
dap_map("<leader>dB", function()
  require("dap").set_breakpoint(vim.fn.input "Breakpoint condition: ")
end, "conditional breakpoint")
dap_map("<leader>dL", function()
  require("dap").list_breakpoints()
  vim.cmd.copen()
end, "list breakpoints")
dap_map("<leader>de", function() require("dap").set_exception_breakpoints { "all" } end, "break on all exceptions")
dap_map("<leader>dr", function() require("dap").continue() end, "run / continue")
dap_map("<leader>dc", function() require("dap").continue() end, "run / continue")
dap_map("<leader>dC", function() require("dap").run_to_cursor() end, "run to cursor")
dap_map("<leader>di", function() require("dap").step_into() end, "step into")
dap_map("<leader>do", function() require("dap").step_over() end, "step over")
dap_map("<leader>du", function() require("dap").step_out() end, "step out")
dap_map("<leader>dl", function() require("dap").run_last() end, "run last")
dap_map("<leader>dR", function() require("dap").repl.toggle() end, "toggle REPL")
dap_map("<leader>dU", function() require("dapui").toggle() end, "toggle UI")
dap_map("<leader>dq", function()
  require("dap").terminate()
  require("dapui").close()
end, "terminate")
map({ "n", "v" }, "<leader>dh", function() require("dapui").eval() end, { desc = "Debug hover / eval expression" })

-- floating diagnostics
map("n", "[d", function()
  vim.diagnostic.jump { count = -1, float = true }
end, { desc = "Go to previous diagnostic" })
map("n", "]d", function()
  vim.diagnostic.jump { count = 1, float = true }
end, { desc = "Go to previous diagnostic" })

-- navigate hunks
map("n", "[c", function()
  if vim.wo.diff then
    return "[c"
  end
  vim.schedule(function()
    require("gitsigns").prev_hunk()
  end)
  return "<Ignore>"
end, { desc = "Jump to previous hunk" })
map("n", "]c", function()
  if vim.wo.diff then
    return "]c"
  end
  vim.schedule(function()
    require("gitsigns").next_hunk()
  end)
  return "<Ignore>"
end, { desc = "Jump to next hunk" })

-- git actions
map("n", "<leader>rh", function()
  require("gitsigns").reset_hunk()
end, { desc = "Reset hunk" })
map("n", "<leader>ph", function()
  require("gitsigns").preview_hunk()
end, { desc = "Preview Hunk" })
map("n", "<leader>gb", function()
  package.loaded.gitsigns.toggle_current_line_blame()
end, { desc = "Blame line" })
map("n", "<leader>td", function()
  require("gitsigns").toggle_deleted()
end, { desc = "Toggle deleted" })

-- noice
map("n", "<leader>dn", "<cmd> NoiceDismiss <CR>", { desc = "Dismiss notifications" })

-- lsp
map("n", "<leader>gd", "<cmd>:Telescope lsp_definitions<CR>", { desc = "Open LSP definitions in telescope" })
map("n", "<leader>gr", "<cmd>:Telescope lsp_references<CR>", { desc = "Open LSP references in telescope" })
map("n", "<leader>gi", "<cmd>:Telescope lsp_implementations<CR>", { desc = "Open LSP references in implementations" })

map("n", ">", "<cmd>vertical resize +5<cr>", { desc = "Increase Window width" })
map("n", "<", "<cmd>vertical resize -5<cr>", { desc = "Decrease Window width" })
map("n", "+", "<cmd>horizontal resize +2<cr>", { desc = "Increase Window Height" })
map("n", "-", "<cmd>horizontal resize -2<cr>", { desc = "Decrease Window Height" })

map("n", "<leader>fm", function()
  require("conform").format()
end, { desc = "Format File" })

-- map("n", "<leader>dt", function()
--   require("gitsigns").diffthis "~"
-- end, "view git diff in split windows")
map("n", "<leader>dT", "<cmd>diffoff<cr>", { desc = "Turn off Diff Mode" })
map("n", "<leader>dt", require("gitsigns").diffthis, { desc = "GitSigns Diff This" })
map("n", "<leader>gs", require("telescope.builtin").git_status, { desc = "Telescope Git Status" })

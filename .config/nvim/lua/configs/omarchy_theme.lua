-- Keeps the base46 highlight cache in step with the Omarchy theme.
--
-- base46 compiles themes/omarchy.lua into a cache that init.lua loads, so the
-- cache has to be rebuilt whenever Omarchy switches theme. Omarchy rewrites
-- theme.generation on every switch; the value the cache was built for is kept
-- in a stamp beside it.
--   sync()   at startup: rebuild only if the theme changed since the last build
--   reload() from the theme-set hook (30-nvim-sync): recolor a running editor

local M = {}

local generation_path = vim.fn.expand "~/.local/state/omarchy/current/theme.generation"

local function read(path)
  local file = io.open(path, "r")
  if not file then
    return nil
  end
  local text = file:read "*a"
  file:close()
  return text
end

local function stamp_path()
  return vim.g.base46_cache .. "omarchy.generation"
end

M.reload = function()
  -- An editor on another theme would overwrite the shared cache with it.
  if require("nvconfig").base46.theme ~= "omarchy" then
    return "skipped"
  end

  package.loaded["themes.omarchy"] = nil
  require("base46").load_all_highlights()

  local file = io.open(stamp_path(), "w")
  if file then
    file:write(read(generation_path) or "")
    file:close()
  end
  return "ok"
end

M.sync = function()
  local generation = read(generation_path)
  if generation and generation ~= read(stamp_path()) then
    pcall(M.reload)
  end
end

return M

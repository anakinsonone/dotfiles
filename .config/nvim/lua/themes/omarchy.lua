-- base46 theme built from the current Omarchy theme's colors.toml, so NvChad
-- follows `omarchy theme set`. configs/omarchy_theme.lua rebuilds the base46
-- cache when the Omarchy theme changes.

local path = vim.fn.expand "~/.local/state/omarchy/current/theme/colors.toml"

-- Tokyo Night, used for any key colors.toml lacks (or when it is missing).
local c = {
  mode = "dark",
  accent = "#7aa2f7",
  selection = "#2f3549",
  muted = "#565f89",
  background = "#1a1b26",
  dark_background = "#16161e",
  darker_background = "#13131a",
  lighter_background = "#24283b",
  foreground = "#c0caf5",
  dark_foreground = "#787c99",
  light_foreground = "#cbccd1",
  bright_foreground = "#d5d6db",
  red = "#f7768e",
  yellow = "#e0af68",
  orange = "#ff9e64",
  green = "#9ece6a",
  cyan = "#7dcfff",
  blue = "#7aa2f7",
  magenta = "#bb9af7",
  brown = "#9d7cd8",
}

local file = io.open(path, "r")
if file then
  for line in file:lines() do
    local key, value = line:match '^%s*([%w_]+)%s*=%s*"([^"]*)"'
    if key and (key == "mode" or value:match "^#%x%x%x%x%x%x$") then
      c[key] = value
    end
  end
  file:close()
end

for _, name in ipairs { "red", "yellow", "green", "cyan", "blue", "magenta" } do
  c["bright_" .. name] = c["bright_" .. name] or c[name]
end

-- Blend colour `a` towards colour `b` by `t` (0..1).
local function mix(a, b, t)
  local out = "#"
  for i = 2, 6, 2 do
    local x, y = tonumber(a:sub(i, i + 1), 16), tonumber(b:sub(i, i + 1), 16)
    out = out .. string.format("%02x", math.floor(x + (y - x) * t + 0.5))
  end
  return out
end

local bg, fg = c.background, c.foreground

local M = {}

M.base_30 = {
  white = fg,
  darker_black = c.darker_background,
  black = bg, -- nvim bg
  black2 = c.dark_background,
  one_bg = mix(bg, fg, 0.07),
  one_bg2 = mix(bg, fg, 0.13),
  one_bg3 = mix(bg, fg, 0.18),
  grey = mix(bg, fg, 0.30),
  grey_fg = mix(c.muted, bg, 0.15),
  grey_fg2 = c.muted,
  light_grey = mix(c.muted, fg, 0.15),
  red = c.red,
  baby_pink = c.bright_red,
  pink = c.bright_magenta,
  line = mix(bg, fg, 0.10), -- for lines like vertsplit
  green = c.green,
  vibrant_green = c.bright_green,
  nord_blue = c.bright_blue,
  blue = c.blue,
  yellow = c.yellow,
  sun = c.bright_yellow,
  purple = c.magenta,
  dark_purple = mix(c.magenta, bg, 0.2),
  teal = c.bright_cyan,
  orange = c.orange,
  cyan = c.cyan,
  statusline_bg = c.dark_background,
  lightbg = c.lighter_background,
  pmenu_bg = c.accent,
  folder_bg = c.accent,
}

M.base_16 = {
  base00 = bg,
  base01 = mix(bg, fg, 0.06),
  base02 = c.selection,
  base03 = mix(bg, fg, 0.30),
  base04 = c.dark_foreground,
  base05 = fg,
  base06 = c.light_foreground,
  base07 = c.bright_foreground,
  base08 = c.red,
  base09 = c.orange,
  base0A = c.yellow,
  base0B = c.green,
  base0C = c.cyan,
  base0D = c.blue,
  base0E = c.magenta,
  base0F = c.brown,
}

M.type = c.mode == "light" and "light" or "dark"

M = require("base46").override_theme(M, "omarchy")

return M

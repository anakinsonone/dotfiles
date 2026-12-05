-- Keep only your personal keybinding overrides here. Add new bindings or
-- unbind defaults before replacing them.
--
-- Omarchy's defaults are loaded before this file, so re-declaring one of them
-- registers a second bind on the same key and both fire. Everything below
-- either takes a key Omarchy leaves free or unbinds the default first.

-- Apps that take over a key Omarchy assigns to something else.
hl.unbind("SUPER + SHIFT + A") -- default: ChatGPT
o.bind("SUPER + SHIFT + A", "Anki", { launch = "anki", focus = "anki" })

hl.unbind("SUPER + SHIFT + C") -- default: Calendar
o.bind("SUPER + SHIFT + C", "Cursor", { launch = "cursor", focus = "cursor" })

-- Vim-style focus navigation. J, K, and L displace Omarchy defaults (toggle
-- split, keybindings menu, workspace layout toggle); H has no default, and its
-- unbind is kept so the set stays correct if that ever changes.
hl.unbind("SUPER + H")
hl.unbind("SUPER + J")
hl.unbind("SUPER + K")
hl.unbind("SUPER + L")

o.bind("SUPER + H", "Move focus left", hl.dsp.focus({ direction = "l" }))
o.bind("SUPER + J", "Move focus down", hl.dsp.focus({ direction = "d" }))
o.bind("SUPER + K", "Move focus up", hl.dsp.focus({ direction = "u" }))
o.bind("SUPER + L", "Move focus right", hl.dsp.focus({ direction = "r" }))

-- Flip the focused window's split: two windows side by side become stacked,
-- and back again. Omarchy puts this on SUPER + J, which the focus binding
-- above took over, so it lives on SUPER + ALT + J here.
o.bind("SUPER + ALT + J", "Toggle window split", hl.dsp.layout("togglesplit"))

-- Vim-style window grouping on keys Omarchy leaves free.
o.bind("SUPER + SHIFT + H", "Move window into group on left", hl.dsp.window.move({ into_group = "l" }))
o.bind("SUPER + SHIFT + L", "Move window into group on right", hl.dsp.window.move({ into_group = "r" }))
o.bind("SUPER + SHIFT + J", "Move window out of group", hl.dsp.window.move({ out_of_group = true }))


-- Dictation keys from before Alt + Space and Right Alt became the defaults.
-- Remove these lines to give the keys back to applications.
if o.dictation_installed and o.dictation_installed() then
  o.rebind("SUPER + CTRL + X", "Toggle dictation", "omarchy-dictation toggle")
  o.bind_hold("F9", "Start dictation (push-to-talk)", "omarchy-dictation start", "Stop dictation (push-to-talk)", "omarchy-dictation stop")
end

-- Stage Manager (anakin.stage shell plugin): group tabs as previews on the left.
o.bind("SUPER + Z", "Toggle Stage Manager", "omarchy-shell anakin.stage toggle")

-- Notification Center (anakin.notifications shell plugin).
o.bind("SUPER + N", "Notification Center", "omarchy-shell anakin.notifications toggle")

-- Liquid Glass (omarchy-liquid-glass). SUPER+SHIFT+G and SUPER+ALT+G are taken
-- by Omarchy (Signal, move out of group), so these sit on SUPER+CTRL.
o.bind("SUPER + CTRL + G", "Liquid Glass: toggle everything", "$HOME/.local/bin/omarchy-liquid-glass toggle all")
o.bind("SUPER + CTRL + SHIFT + G", "Liquid Glass: toggle shell", "$HOME/.local/bin/omarchy-liquid-glass toggle shell")
o.bind("SUPER + CTRL + ALT + G", "Liquid Glass: toggle windows", "$HOME/.local/bin/omarchy-liquid-glass toggle windows")
-- Omarchy binds SUPER + ALT + 1..5 to "switch to group window N"; the Stage
-- number badges go higher, so cover 6..9 too.
for index = 6, 9 do
  o.bind("SUPER + ALT + code:" .. tostring(index + 9), "Switch to group window " .. index, hl.dsp.group.active({ index = index }))
end

-- Omarchy 4.6 added second keys for the theme and background menus. They stay
-- on SUPER + SHIFT + CTRL + SPACE and SUPER + CTRL + SPACE; the extras go, and
-- SUPER + CTRL + T opens Activity (btop) again as it did before, as its only
-- key.
o.rebind("SUPER + CTRL + W", "Network", { panel = "omarchy.network" }) -- default: Background switcher
hl.unbind("SUPER + CTRL + N") -- default: Network
hl.unbind("SUPER + SHIFT + T") -- default: Activity
o.rebind("SUPER + CTRL + T", "Activity", { tui = "btop" }) -- default: Theme menu

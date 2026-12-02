hl.config({
  general = {
    gaps_in = 2,
    gaps_out = 5,
    border_size = 1,
  },
  decoration = {
    rounding = 5,
  },
  -- Grouped windows get a brighter border than ordinary ones. With stage mode
  -- on (anakin.stage) the tab bar is hidden, and nothing else tells a group's
  -- front window from a window that is on its own. The theme sets these to the
  -- ordinary border colours; an unfocused group stays brighter than an
  -- ordinary focused window (#8d8d8d).
  group = {
    col = {
      border_active = "rgba(ffffffff)",
      border_inactive = "rgba(c8c8c8cc)",
      border_locked_active = "rgba(ffffffff)",
      border_locked_inactive = "rgba(c8c8c8cc)",
    },
  },
})

-- ...and a thicker one: 2px against the ordinary 1px.
o.window({ group = true }, { border_size = 2 })

-- Opt another application in to Omarchy's standard transparency.
-- Find its class with: hyprctl clients
-- o.transparent_window("my-app")
-- o.transparent_window("my-app", "0.9 0.85") -- Custom active/inactive opacity.

-- Animations: windows open and close with a quick, small scale and fade (no
-- bounce); workspaces slide. Speed is in tenths of a second.
hl.curve("easeInCubic", { type = "bezier", points = { { 0.32, 0 }, { 0.67, 0 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0 }, { 0.35, 1 } } })

hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.5, bezier = "easeOutQuint", style = "popin 95%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.5, bezier = "easeInCubic", style = "popin 95%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 2, bezier = "easeOutQuint" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.5, bezier = "easeInCubic" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.5, bezier = "easeOutQuint", style = "slide" })

-- Notification Center (anakin.notifications) animates itself: no compositor
-- fade. Its blur comes with Liquid Glass (omarchy-liquid-glass).
hl.layer_rule({ match = { namespace = "^anakin-notification-center$" }, no_anim = true, animation = "none" })

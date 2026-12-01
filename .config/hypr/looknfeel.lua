hl.config({
  general = {
    gaps_in = 2,
    gaps_out = 5,
    border_size = 1,
  },
  decoration = {
    rounding = 5,
  },
})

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

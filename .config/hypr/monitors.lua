-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- List current monitors and supported resolutions with: hyprctl monitors all

local omarchy_gdk_scale = 1
hl.env("GDK_SCALE", tostring(omarchy_gdk_scale))

-- built-in display
hl.monitor({ output = "eDP-1", mode = "1920x1080@60.01", position = "0x0", scale = 1 })
-- mine
-- hl.monitor({ output = "HDMI-A-2", mode = "2560x1440@100.00", position = "auto-center-up", scale = 1 })
-- akola
hl.monitor({ output = "HDMI-A-2", mode = "1920x1080@100.00", position = "auto-center-up", scale = 0.95 })
-- dhomane
-- hl.monitor({ output = "HDMI-A-2", mode = "2560x1080@60.00", position = "auto-center-up", scale = 1 })

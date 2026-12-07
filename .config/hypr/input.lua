hl.config({
	input = {
		kb_layout = "us,jp",
		kb_options = "ctrl:swapcaps,altwin:swap_lalt_lwin",
		-- kb_options = "ctrl:swapcaps",
		repeat_rate = 40,
		repeat_delay = 600,
		numlock_by_default = true,
		natural_scroll = true,
		touchpad = {
			natural_scroll = true,
			clickfinger_behavior = true,
			scroll_factor = 0.4,
			disable_while_typing = false,
		},
	},
})

o.window("(Alacritty|kitty|foot)", { scroll_touchpad = 1.5 })
o.window("com.mitchellh.ghostty", { scroll_touchpad = 0.2 })

-- The Logitech G402 alone: slower pointer (libinput offset, -1 to 1, 0 = default).
hl.device({ name = "logitech-gaming-mouse-g402", sensitivity = -0.9 })

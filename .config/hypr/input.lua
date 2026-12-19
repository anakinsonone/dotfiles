hl.config({
	input = {
		kb_layout = "us,jp",
		-- Every keyboard, the laptop's own included. The Keychron gets its own
		-- options further down.
		kb_options = "ctrl:swapcaps",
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
hl.device({ name = "logitech-gaming-mouse-g402", sensitivity = -0.5 })

-- The Keychron K2 alone: also swap left Alt and left Super. It applies itself
-- when the keyboard connects and the laptop's keys stay as above. Two names,
-- the first is Bluetooth (confirmed), the second a guess for the cable; check with
-- `hyprctl devices` if neither takes.
for _, name in ipairs({ "keychron-k2-keyboard", "keychron-keychron-k2" }) do
	hl.device({ name = name, kb_options = "ctrl:swapcaps,altwin:swap_lalt_lwin" })
end

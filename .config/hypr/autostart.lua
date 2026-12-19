-- Extra autostart processes.
o.exec_on_start("fcitx5 -d --replace")
o.exec_on_start("gnome-keyring-daemon --start --components=secrets")
o.exec_on_start("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")

-- Plays a sound for each notification toast; see ~/.local/bin/omarchy-notification-sound.
o.exec_on_start("omarchy-notification-sound")

-- Night light schedule (23:00 on, 07:00 off); see hyprsunset.conf.
o.launch_on_start("hyprsunset")

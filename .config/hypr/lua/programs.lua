---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
terminal = "kitty"
fileManager = "kitty -e vifm"
menu = "rofi -show drun -theme app-launcher"
bgreload = "killall -e hyprpaper & sleep 1; hyprpaper &"

-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
hl.on("hyprland.start", function()
	hl.exec_cmd("waybar")
	hl.exec_cmd("playerctld daemon")
	hl.exec_cmd("hyprpaper")
end)

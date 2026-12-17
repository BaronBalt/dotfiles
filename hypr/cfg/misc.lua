-- Miscellaneous.
-- https://wiki.hypr.land/Configuring/Basics/Variables/

hl.config({
	misc = {
		force_default_wallpaper = -1, -- Set to 0 or 1 to disable the anime mascot wallpapers
		disable_hyprland_logo = false, -- If true disables the random hyprland logo / anime girl background. :(
		-- if hyprlock ever crashes while locked, a new hyprlock may take over the lock
		-- (from a TTY: hyprctl --instance 0 dispatch 'hl.dsp.exec_cmd("hyprlock")')
		allow_session_lock_restore = true,
	},
	-- TEMPORARY (2026-12-16): full logs to debug the 90 s logouts after a slow login.
	-- Log: $XDG_RUNTIME_DIR/hypr/<instance>/hyprland.log. Remove once solved.
	debug = {
		disable_logs = false,
	},
})

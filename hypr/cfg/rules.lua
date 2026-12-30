-- Window and layer rules.
-- https://wiki.hypr.land/Configuring/Basics/Window-Rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
	-- Ignore maximize requests from all apps. You'll probably like this.
	name = "suppress-maximize-events",
	match = { class = ".*" },

	suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
	-- Fix some dragging issues with XWayland
	name = "fix-xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},

	no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
	name = "move-hyprland-run",
	match = { class = "hyprland-run" },

	move = "20 monitor_h-120",
	float = true,
})

-- Floating terminals spawned by SUPER+SHIFT+E.
hl.window_rule({
	name = "floating-scratch-terminals",
	match = { class = ".*\\.floating\\..*" },

	float = true,
	size = { "monitor_w * 0.35", "monitor_h * 0.45" },
	center = true,
})

-- Frosted glass behind the Quickshell bar (and its dropdowns and tooltips, which
-- are popups of it), the launcher, notifications and the volume OSD. Their
-- backgrounds are translucent (Theme.barBg / panelBg); ignore_alpha keeps the
-- fully transparent space around them unblurred.
hl.layer_rule({
	name = "quickshell-glass",
	match = { namespace = "^quickshell-(bar|launcher|notifications|osd|switcher|overview)$" },

	blur = true,
	blur_popups = true,
	ignore_alpha = 0.2,
})

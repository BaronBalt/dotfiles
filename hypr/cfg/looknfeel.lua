-- Gaps, borders, rounding, shadow, groupbar.
-- https://wiki.hypr.land/Configuring/Basics/Variables/

hl.config({
	general = {
		-- gaps_in is a half-gap, so 4 gives 8px between adjacent windows.
		gaps_in = 6,
		gaps_out = 12,

		border_size = 1,

		col = {
			active_border = "rgb(cba6f7)",
			inactive_border = "rgba(45475aaa)",
		},

		resize_on_border = false,
		allow_tearing = false,

		layout = "dwindle",
	},

	decoration = {
		rounding = 0,
		rounding_power = 2,

		active_opacity = 1.0,
		inactive_opacity = 1.0,

		shadow = {
			enabled = true,
			range = 4,
			render_power = 3,
			color = 0xee1a1a1a,
		},

		blur = {
			enabled = true,
			size = 3,
			passes = 1,
			vibrancy = 0.1696,
		},
	},

	-- Tabbed-column indicator. Titles are off so it stays a slim colour bar.
	group = {
		groupbar = {
			enabled = true,
			render_titles = false,
			gradients = false,
			height = 8,
			indicator_height = 6,
			indicator_gap = 2,
			rounding = 4,
			col = {
				active = "rgb(ea7fff)",
				inactive = "rgb(613583)",
			},
		},
	},

	animations = {
		enabled = true,
	},
})

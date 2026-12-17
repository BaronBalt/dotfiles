-- Gaps, borders, rounding, shadow, groupbar.
-- https://wiki.hypr.land/Configuring/Basics/Variables/

hl.config({
	general = {
		-- gaps_in is a half-gap, so 4 gives 8px between adjacent windows.
		gaps_in = 6,
		gaps_out = 12,

		border_size = 1,

		col = {
			active_border = "rgb(cba6f7)", -- mauve
			inactive_border = "rgb(313244)", -- surface0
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
			color = 0xee11111b, -- crust
		},

		blur = {
			enabled = true,
			size = 6, -- frosted glass for the bar and pop-ups (rules.lua) and kitty
			passes = 3,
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
			rounding = 0,
			col = {
				active = "rgb(cba6f7)", -- mauve, like the active border
				inactive = "rgb(45475a)", -- surface1
			},
		},
	},

	animations = {
		enabled = true,
	},
})

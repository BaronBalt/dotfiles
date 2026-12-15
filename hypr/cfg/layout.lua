-- Layout engines and workspace rules.
-- https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/

-- Ref https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
hl.config({
	dwindle = {
		preserve_split = true, -- You probably want this
	},
})

-- See https://wiki.hypr.land/Configuring/Layouts/Master-Layout/ for more
hl.config({
	master = {
		new_status = "master",
	},
})

-- See https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/ for more
hl.config({
	scrolling = {
		-- Widths cycled by "colresize +conf" / "-conf".
		explicit_column_widths = "0.333, 0.5, 0.667, 1.0",
		column_width = 0.5,

		-- 1 = fit the focused column into view rather than centering it.
		focus_fit_method = 1,

		-- Keep a lone column at its own width instead of spanning the screen.
		-- Set focus_fit_method = 0 above if you would rather it be centered.
		fullscreen_on_one_column = false,

		follow_focus = true,

		-- Do not wrap around at the ends of the tape.
		wrap_focus = false,
		wrap_swapcol = false,

		direction = "right",
	},
})

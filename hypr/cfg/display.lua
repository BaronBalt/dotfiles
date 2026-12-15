-- Monitors. Matched on description; run `hyprctl monitors` for names.
-- https://wiki.hypr.land/Configuring/Basics/Monitors/

hl.monitor({
	output = "desc:Acer Technologies XV272U V3 1322131231233",
	mode = "2560x1440@179.88Hz",
	position = "0x0",
	scale = 1,
	vrr = 1,
})
hl.monitor({
	output = "desc:HP Inc. OMEN by HP 25 3CQ8221847",
	mode = "1920x1080@143.99Hz",
	position = "auto-right",
	scale = 1,
})
hl.monitor({
	output = "desc:Acer Technologies Acer G245HQ LKK0W0144300",
	mode = "1920x1080@60.00Hz",
	position = "auto-left",
	scale = 1,
})

-- Rule for plugging in new monitors
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
	cursor = {
		default_monitor = "desc:Acer Technologies XV272U V3 1322131231233",
	},
})

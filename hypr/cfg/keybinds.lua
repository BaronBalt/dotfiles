-- Key bindings.
-- https://wiki.hypr.land/Configuring/Basics/Binds/

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

hl.config({
	binds = {
		workspace_back_and_forth = false, -- Super+<current workspace> does nothing
		scroll_event_delay = 150,
	},
})

-- ─── Applications ───
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd("kitty"), { description = "Terminal: kitty" })
-- launcher, clipboard, calculator and emoji picker are one Quickshell window (quickshell/Launcher.qml)
hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd("qs ipc call launcher toggle apps"), { description = "App launcher" })
hl.bind(mainMod .. " + Insert", hl.dsp.exec_cmd("qs ipc call launcher toggle calc"), { description = "Calculator" })
hl.bind(mainMod .. " + I", hl.dsp.exec_cmd("qs ipc call launcher toggle emoji"), { description = "Emoji picker" })
hl.bind(mainMod .. " + SHIFT + Return", hl.dsp.exec_cmd("zen-browser"), { description = "Browser: zen" })
hl.bind(mainMod .. " + SHIFT + D", hl.dsp.exec_cmd("vesktop"), { description = "Discord: vesktop" })
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd("spotify-launcher"), { description = "Music: Spotify" })
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd("bitwarden-desktop"), { description = "Passwords: Bitwarden" })
hl.bind(mainMod .. " + ALT + L", hl.dsp.exec_cmd("hyprlock"), { description = "Lock screen: hyprlock" })
hl.bind(
	mainMod .. " + Escape",
	hl.dsp.exec_cmd("bar-panel power"),
	{ description = "Session menu: bar power dropdown" }
)
hl.bind(
	mainMod .. " + V",
	hl.dsp.exec_cmd("qs ipc call launcher toggle clipboard"),
	{ description = "Clipboard history" }
)
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("thunar"), { description = "File manager: Thunar" })
hl.bind(
	mainMod .. " + SHIFT + E",
	hl.dsp.exec_cmd("dbus-launch thunar --name dot.floating.thunar"),
	{ description = "File manager (floating): Thunar" }
)
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("qs kill; qs -d"))

-- ─── Discord ───
-- Middle click (scroll wheel press) → Toggle Mute (Discord default: Ctrl+Shift+M),
-- sent straight to the Discord/Vesktop window so it works without focus on Wayland.
-- Note: this consumes middle click everywhere (no paste, no middle-click in browsers).
hl.bind(
	"mouse:274",
	hl.dsp.send_shortcut({ mods = "CTRL SHIFT", key = "M", window = "class:^(discord|vesktop)$" }),
	{ description = "Discord: toggle mute" }
)

-- ─── Media controls ───
-- The bar's OSD (quickshell/Osd.qml) shows any volume or mute change by itself.
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
	{ locked = true, repeating = true }
)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })

-- ─── Brightness controls ───
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("qs ipc call osd brightness up"), { locked = true, repeating = true })
hl.bind(
	"XF86MonBrightnessDown",
	hl.dsp.exec_cmd("qs ipc call osd brightness down"),
	{ locked = true, repeating = true }
)

-- ─── Window movement and focus ───
hl.bind(mainMod .. " + Q", hl.dsp.window.close(), { description = "Close window" })

-- Switch between dwindle and scrolling
hl.bind(mainMod .. " + L", function()
	local ws = hl.get_active_workspace()
	if ws == nil then
		return
	end

	if ws.tiled_layout == "dwindle" then
		hl.config({
			general = {
				layout = "scrolling",
			},
		})
	else
		hl.config({
			general = {
				layout = "dwindle",
			},
		})
	end
end)

-- Horizontal focus + move
for key, dir in pairs({
	Left = "left",
	Right = "right",
}) do
	hl.bind(mainMod .. " + " .. key, function()
		local ws = hl.get_active_workspace()
		if ws == nil then
			return
		end

		if ws.tiled_layout == "scrolling" then
			hl.dispatch(hl.dsp.layout("focus " .. dir:sub(1, 1)))
		elseif ws.tiled_layout == "dwindle" then
			hl.dispatch(hl.dsp.focus({ direction = dir }))
		end
	end)

	hl.bind(mainMod .. " + CTRL + " .. key, function()
		local ws = hl.get_active_workspace()
		if ws == nil then
			return
		end

		if ws.tiled_layout == "scrolling" then
			-- Swap the focused column with its neighbor
			hl.dispatch(hl.dsp.layout("swapcol " .. dir:sub(1, 1)))
		elseif ws.tiled_layout == "dwindle" then
			hl.dispatch(hl.dsp.window.move({ direction = dir }))
		end
	end)
end

-- Vertical focus + move
for key, dir in pairs({
	Up = "u",
	Down = "d",
}) do
	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ direction = dir }))

	hl.bind(mainMod .. " + CTRL + " .. key, hl.dsp.window.move({ direction = dir }))
end

-- There is no layout message for first/last column, so pick the tiled window with
-- the smallest/largest x on the workspace and focus it directly.
local function focusEdgeColumn(edge)
	return function()
		local ws = hl.get_active_workspace()
		if not ws then
			return
		end
		local wins = hl.get_workspace_windows(ws)
		if not wins then
			return
		end
		local best
		for _, w in ipairs(wins) do
			if not w.floating and w.at then
				if not best then
					best = w
				elseif edge == "first" and w.at.x < best.at.x then
					best = w
				elseif edge == "last" and w.at.x > best.at.x then
					best = w
				end
			end
		end
		if best then
			hl.dispatch(hl.dsp.focus({ window = best }))
		end
	end
end

hl.bind(mainMod .. " + Home", focusEdgeColumn("first"), { description = "Focus first column" })
hl.bind(mainMod .. " + End", focusEdgeColumn("last"), { description = "Focus last column" })

-- ─── Column layout controls ───
hl.bind(mainMod .. " + R", hl.dsp.layout("colresize +conf"), { description = "Cycle preset column widths" })
hl.bind(mainMod .. " + CTRL + F", hl.dsp.layout("fit expand"), { description = "Expand column to free space" })
hl.bind(mainMod .. " + C", hl.dsp.layout("fit_into_view"), { description = "Fit column into view" })
hl.bind(mainMod .. " + CTRL + C", hl.dsp.layout("fit visible"), { description = "Fit visible columns" })
hl.bind(mainMod .. " + Comma", hl.dsp.layout("consume_or_expel prev"), { description = "Consume/expel window left" })
hl.bind(mainMod .. " + Period", hl.dsp.layout("consume_or_expel next"), { description = "Consume/expel window right" })
hl.bind(mainMod .. " + O", hl.dsp.layout("promote"), { description = "Promote window to its own column" })

-- SHIFT: monitors. SHIFT+CTRL: send the window to that monitor.
for key, dir in pairs({ Left = "l", Right = "r", Up = "u", Down = "d" }) do
	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.focus({ monitor = dir }))
	hl.bind(mainMod .. " + SHIFT + CTRL + " .. key, hl.dsp.window.move({ monitor = dir, follow = true }))
end

package.path = package.path .. ";./?.lua;./?/init.lua"
local smw = require("plugins.split-monitor-workspaces")

smw.setup({
	workspace_count = 4,

	-- by description, not port, so swapping cables keeps the numbering
	-- (left 1-4, middle 5-8, right 9-12)
	monitor_priority = {
		"desc:Acer Technologies Acer G245HQ LKK0W0144300",
		"desc:Acer Technologies XV272U V3 1322131231233",
		"desc:HP Inc. OMEN by HP 25 3CQ8221847",
	},

	keep_focused = true,
	enable_persistent_workspaces = true,
})

-- ─── Workspace switching ───
for i = 1, smw.get_amount_of_workspaces() do
	local n = tostring(i)
	if n == "10" then
		n = "0"
	end -- Optional if you configured 10 workspaces: bind workspace 10 to SUPER + 0
	-- Switch to the Nth workspace on the currently focused monitor.
	hl.bind(mainMod .. " +" .. n, smw.workspace(n))
	-- Move the active window to the Nth workspace on the currently focused monitor silently (no focus change).
	hl.bind(mainMod .. " + SHIFT +" .. n, smw.move_to_workspace(n))
end

-- every monitor's workspaces with live previews (quickshell/Overview.qml)
hl.bind(mainMod .. " + Tab", hl.dsp.exec_cmd("qs ipc call overview toggle"), { description = "Workspace overview" })

-- window switcher with live previews (quickshell/Switcher.qml): hold Alt, tap Tab,
-- let go to switch. A release bind for Alt is cancelled by the Tab press, so a
-- timer watches Alt instead and tells the switcher when it's let go.
local altWatch = nil
local function watchAlt()
	if altWatch then
		altWatch:set_enabled(true)
		return
	end
	altWatch = hl.timer(function()
		if not (hl.is_key_down("Alt_L") or hl.is_key_down("Meta_L")) then
			altWatch:set_enabled(false)
			hl.exec_cmd("qs ipc call switcher release")
		end
	end, { timeout = 25, type = "repeat" })
end
local function switcher(cmd)
	return function()
		hl.exec_cmd("qs ipc call switcher " .. cmd)
		watchAlt()
	end
end
hl.bind("ALT + Tab", switcher("next"), { description = "Window switcher" })
hl.bind("ALT + SHIFT + Tab", switcher("prev"), { description = "Window switcher (back)" })

-- Mod+scroll walks workspaces; CTRL drags the focused window along.
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "r+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "r-1" }))
hl.bind(mainMod .. " + CTRL + mouse_down", hl.dsp.window.move({ workspace = "r+1", follow = true }))
hl.bind(mainMod .. " + CTRL + mouse_up", hl.dsp.window.move({ workspace = "r-1", follow = true }))

-- Horizontal scroll (and Mod+SHIFT+scroll) moves focus sideways.
hl.bind(mainMod .. " + mouse_right", hl.dsp.layout("focus r"))
hl.bind(mainMod .. " + mouse_left", hl.dsp.layout("focus l"))
hl.bind(mainMod .. " + SHIFT + mouse_down", hl.dsp.layout("focus r"))
hl.bind(mainMod .. " + SHIFT + mouse_up", hl.dsp.layout("focus l"))
hl.bind(mainMod .. " + CTRL + mouse_right", hl.dsp.layout("swapcol r"))
hl.bind(mainMod .. " + CTRL + mouse_left", hl.dsp.layout("swapcol l"))
hl.bind(mainMod .. " + CTRL + SHIFT + mouse_down", hl.dsp.layout("swapcol r"))
hl.bind(mainMod .. " + CTRL + SHIFT + mouse_up", hl.dsp.layout("swapcol l"))

-- ─── Modes ───
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }), { description = "Toggle fullscreen" })
hl.bind(
	mainMod .. " + SHIFT + F",
	hl.dsp.window.fullscreen({ mode = "maximized" }),
	{ description = "Maximize window" }
)
hl.bind(mainMod .. " + T", hl.dsp.window.float({ action = "toggle" }), { description = "Toggle window floating" })
hl.bind(mainMod .. " + W", hl.dsp.group.toggle(), { description = "Toggle tabbed group" })

-- Resize the focused window by 10% of the current monitor. hl.dsp.window.resize
-- only takes pixels, so the step is computed per monitor at press time.
local function resizeStep(axis, sign)
	return function()
		local m = hl.get_active_monitor()
		if not m then
			return
		end
		local step = math.floor((axis == "x" and m.width or m.height) * 0.1 + 0.5) * sign
		hl.dispatch(hl.dsp.window.resize({
			x = axis == "x" and step or 0,
			y = axis == "y" and step or 0,
			relative = true,
		}))
	end
end

-- colresize takes a screen fraction directly.
hl.bind(mainMod .. " + Minus", hl.dsp.layout("colresize -0.1"), { repeating = true, description = "Shrink column 10%" })
hl.bind(mainMod .. " + Plus", hl.dsp.layout("colresize +0.1"), { repeating = true, description = "Grow column 10%" })
hl.bind(mainMod .. " + SHIFT + Minus", resizeStep("y", -1), { repeating = true, description = "Shrink height 10%" })
hl.bind(mainMod .. " + SHIFT + Plus", resizeStep("y", 1), { repeating = true, description = "Grow height 10%" })

-- ─── Move/resize windows with the mouse ───
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- ─── Scratchpad ───
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- ─── Screenshots ───
-- Copied to the clipboard; the preview notification has Save (~/Pictures/Screenshots)
-- and Open. In region mode, click a window instead of dragging to take all of it.
-- ~/dotfiles/bin/screenshot; `screenshot all` takes every monitor.
hl.bind("CTRL + SHIFT + 1", hl.dsp.exec_cmd("screenshot region"), { description = "Screenshot: region" })
hl.bind("CTRL + SHIFT + 2", hl.dsp.exec_cmd("screenshot window"), { description = "Screenshot: window" })
hl.bind("CTRL + SHIFT + 3", hl.dsp.exec_cmd("screenshot screen"), { description = "Screenshot: monitor" })

-- ─── Exit / power ───
hl.bind(
	"CTRL + ALT + Delete",
	hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"),
	{ description = "Exit Hyprland" }
)

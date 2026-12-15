# dotfiles

Hyprland desktop on CachyOS, themed Catppuccin Mocha (mauve).

```sh
git clone --recurse-submodules https://github.com/BaronBalt/dotfiles ~/dotfiles
ln -s ~/dotfiles/hypr ~/.config/hypr
ln -s ~/dotfiles/quickshell ~/.config/quickshell
```

## hypr

Hyprland with the Lua config: `hyprland.lua` just requires the files in `cfg/`
(display, env, looknfeel, animation, layout, misc, input, keybinds, rules, autostart).
Also `hyprlock.conf`, `hypridle.conf` and the Catppuccin `mocha.conf` palette.

[split-monitor-workspaces](https://github.com/zjeffer/split-monitor-workspaces) is a
git submodule in `plugins/`; it gives each monitor its own 4 workspaces.
Monitor names and modes in `cfg/display.lua` are specific to this machine.

## quickshell

A [Quickshell](https://quickshell.org) bar for Hyprland, themed Catppuccin Mocha.
It started as a port of a Waybar config and grew dropdowns for most modules:

- **Workspaces**: per-monitor dots (for split-monitor-workspaces); click or scroll to switch
- **cpucat**: an animated cat that runs faster under CPU load and sleeps when idle; click for CPU/GPU/memory/disk stats with graphs
- **Clock**: click for a calendar with ISO week numbers and the weather (wttr.in)
- **Media**: now playing from any MPRIS player; click for cover art, seeking and controls
- **Tray**: collapsed into a button that slides the icons out
- **Night light**: hyprsunset temperature, brightness, presets and an on/off schedule
- **Bluetooth**: power, connect/disconnect, scan and pair
- **Sound**: output/input devices with live levels, per-app volume, headset battery (headsetcontrol)

Every dropdown can also be toggled from a shell, e.g. `qs ipc call sound-DP-2 toggle`.

Started by `qs` from `hypr/cfg/autostart.lua`; Super+Shift+R restarts it.

Needs the Waycat font for the cat, JetBrainsMono Nerd Font Propo, and optionally
hyprsunset, headsetcontrol, nvidia-smi, pavucontrol and blueman. The power button
runs a `power-menu` script from `PATH`.

# dotfiles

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

### Install

```sh
ln -s ~/dotfiles/quickshell ~/.config/quickshell
qs
```

Needs the Waycat font for the cat, JetBrainsMono Nerd Font Propo, and optionally
hyprsunset, headsetcontrol, nvidia-smi, pavucontrol and blueman. The power button
runs a `power-menu` script from `PATH`.

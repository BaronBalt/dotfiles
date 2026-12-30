# dotfiles

Hyprland desktop on CachyOS, themed Catppuccin Mocha (mauve).

<img width="2560" height="1440" alt="image" src="https://github.com/user-attachments/assets/f81024f8-e951-49af-ab53-37abcbd62288" />

## Clone instructions

```sh
git clone --recurse-submodules https://github.com/BaronBalt/dotfiles ~/dotfiles
cd ~/dotfiles

# home-path filter: qt5ct/qt6ct save absolute paths; the repo keeps them as ~
git config filter.homepath.clean 'sed "s|$HOME/|~/|g"'
git config filter.homepath.smudge 'sed "s|=~/|=$HOME/|g"'
git config filter.homepath.required true
rm qt5ct/qt5ct.conf qt6ct/qt6ct.conf && git checkout -- qt5ct qt6ct

# configs: link whole folders into ~/.config
for d in hypr quickshell kitty fish nvim satty btop fastfetch gtk-3.0 gtk-4.0 qt5ct qt6ct Kvantum pipewire wireplumber; do
  ln -s ~/dotfiles/$d ~/.config/$d
done

# scripts and user services: link single files (those folders hold other things)
mkdir -p ~/.local/bin ~/.config/systemd/user
ln -s ~/dotfiles/bin/* ~/.local/bin/
ln -s ~/dotfiles/systemd/user/*.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable mic-setup.service nvibrant.service mullvad-discord.service
```

## hypr

Hyprland with the Lua config: `hyprland.lua` just requires the files in `cfg/`
(display, env, looknfeel, animation, layout, misc, input, keybinds, rules, autostart).
Also `hyprlock.conf` (styled like the bar: square panel on the 27", weather and now playing),
`hypridle.conf` and the Catppuccin `mocha.conf` palette.

[split-monitor-workspaces](https://github.com/zjeffer/split-monitor-workspaces) is a
git submodule in `plugins/`; it gives each monitor its own 4 workspaces.
Monitor names and modes in `cfg/display.lua` are specific to this machine.

## quickshell

A [Quickshell](https://quickshell.org) bar for Hyprland, themed Catppuccin Mocha.
It started as a port of a Waybar config and grew dropdowns for most modules:

- **Workspaces**: per-monitor dots (for split-monitor-workspaces); click or scroll to switch
- **cpucat**: an animated cat that runs faster under CPU load and sleeps when idle; click for CPU/GPU/memory/disk stats with graphs
- **Clock**: click for a calendar with ISO week numbers and the weather (wttr.in)
- **Media**: now playing from any MPRIS player; click for cover art, seeking and controls. Titles are tidied
  by the rules in `quickshell/titles.js` (e.g. "Rive | Watch | The Goonies" shows as "The Goonies")
- **Tray**: a chevron that opens a Windows-style grid of tray icons; right click an icon for its menu
- **Night light**: hyprsunset temperature, brightness, presets and an on/off schedule
- **Bluetooth**: power, connect/disconnect, scan and pair
- **Sound**: output/input devices with live levels, per-app volume, headset battery (headsetcontrol)
- **Network**: active connection (link speed, addresses, gateway, DNS), live up/down graph,
  a speed test (`scripts/speedtest.sh`, curl against Tele2's speedtest.tele2.net; last result kept),
  Wi-Fi networks with password entry when there's a Wi-Fi card, Tailscale and the other devices
  in the tailnet; click an address to copy it, right click opens `nmtui`
- **Mullvad VPN** (shield, hidden without Mullvad; red when Mullvad blocks traffic): state, server
  and IP, Connect/Disconnect, relay location by country or city, lockdown mode, auto-connect and LAN
  sharing, account expiry with an "Add time" link to mullvad.net (also the main button when the
  account has run out); right click opens the Mullvad app. `Mullvad.qml` follows
  `mullvad status -j listen`; `scripts/mullvad-info.py` reads the settings (never the account number)
- **Launcher** (Super+Space): apps by fuzzy search and how often you use them, clipboard history
  (Super+V; Clear all wipes it, after a second click), a calculator (Super+Insert), an emoji
  picker (Super+I; a grid by category like a phone's emoji keyboard, with a Recent tab first;
  arrows move, Enter or click copies) and a wallpaper picker (thumbnails of `~/Pictures/Wallpapers`;
  Enter or click sets every monitor, with Shift only the focused one) in one window; Tab switches between
  them. Typing a sum in Apps shows the answer too. `qs ipc call launcher toggle apps|clipboard|calc|emoji|wallpaper`.
  The emoji list, `emoji.json`, is made by `scripts/make-emoji.py` from Unicode's emoji-test.txt
  (names, order, categories; no skin-tone variants; hearts moved to Symbols as on a phone) plus
  the gemoji shortcodes VSCodium ships
- **Workspace overview** (Super+Tab): each monitor is a column and its workspaces are the rows, with
  live previews of the windows in place. Click a window or workspace to go there, drag a window onto
  another workspace to move it; arrows + Enter, 1-4 and Esc work too. `qs ipc call overview toggle`
- **Window switcher** (Alt+Tab): recently used windows as live previews with icon, title and
  workspace. Hold Alt and tap Tab (Shift+Tab goes back), let go to switch; a quick Alt+Tab
  flips to the previous window. Arrows, Enter, click and Esc work too. A timer in
  `hypr/cfg/keybinds.lua` watches for Alt's release. `qs ipc call switcher next|prev`
- **OSD**: volume, mute, mic mute and output-device changes (from anywhere) and brightness
  (`qs ipc call osd brightness up|down`) shown under the bar; replaces swayosd
- **Notifications**: the bar is the notification daemon (no swaync/dunst). Pop-ups top right on the
  focused monitor, the bell's dropdown keeps the history with clear all and do-not-disturb;
  right click the bell toggles do-not-disturb. `qs ipc call notifications toggleDnd | clearAll`.
  swaync and dunst are masked (`systemctl --user mask swaync dunst`) so D-Bus can't start them instead
- **Power**: lock, log out, suspend, reboot, shut down (the last three ask for a second click)

Every dropdown can also be toggled from a shell on the focused monitor with `bar-panel <name>`
(e.g. `bar-panel power`, bound to Super+Esc), or on a given monitor with `qs ipc call sound-DP-2 toggle`.

Started by `qs` from `hypr/cfg/autostart.lua`; Super+Shift+R restarts it.

Needs the Waycat font for the cat, JetBrainsMono Nerd Font Propo, and optionally
hyprsunset, headsetcontrol, nvidia-smi, pavucontrol and blueman.

## Theming

Catppuccin Mocha with the mauve accent everywhere:
- `kitty` (with `current-theme.conf`; square tabs on top in the bar's style, mauve for the active one)
- `fish` (CachyOS's fish config plus the fastfetch greeting; `conf.d/` has the Catppuccin syntax colours and the
Pure prompt's colours; `fish_variables` stays out of the repo)
- `nvim` (LazyVim, Catppuccin Mocha with a see-through background: `lua/plugins/colorscheme.lua`; plugins install themselves on first start)
- `dbus-1/services/` (Thunar as the "show in folder" handler; link into `~/.local/share/dbus-1/services`)
- `satty` (Mocha palette, square shapes)
- `btop` (Mocha theme, square corners)
- `fastfetch` (the fish greeting, `greeting.fish`: the bar's cat running beside the info, a GIF kitty plays itself; add `source ~/.config/fastfetch/greeting.fish` to `config.fish`. `make-cat.py` renders the frames from the Waycat font)
- `zen/` (Zen browser `userChrome.css` + `user.js`; link both into the profile folder, `chrome/userChrome.css` and `user.js`, then restart Zen)
- GTK 3/4 CSS overrides (`gtk-3.0`, `gtk-4.0`), and Qt via `qt5ct`/`qt6ct` with the Kvantum style and the Catppuccin Mocha mauve theme (`Kvantum/`; needs `kvantum`, `kvantum-qt5` and AUR `kvantum-theme-catppuccin-git`; `QT_QPA_PLATFORMTHEME=qt5ct` is set in `hypr/cfg/env.lua`)

## bin

- `screenshot region|window|screen|all`: copies to the clipboard and shows a preview notification
  (click it to mark it up in satty) with Save (to `~/Pictures/Screenshots`) and Open. Region uses slurp in Mocha colours; click a
  window instead of dragging to take all of it. Ctrl+Shift+1/2/3 = region / window / monitor
- `wallpaper set FILE [MONITOR]`: sets the wallpaper with awww. The lock screen (hyprlock) and the login
  screen (SDDM, see system/boot) follow the main monitor's picture. The launcher's Wallpapers tab uses it. The main monitor
  is matched by description (`WALLPAPER_MAIN`, default XV272U). Needs ImageMagick; run `wallpaper sync` once on a new install
- `bar-panel`: toggle a bar dropdown on the focused monitor (`bar-panel power`)
- `mic-setup`: pins an AT2020USB+ to 0 dB hardware gain and 60% capture volume at login

## pipewire / wireplumber

The rest of the AT2020USB+ fix:

- `wireplumber/.../50-at2020-soft-mixer.conf`: soft-mixer, so the desktop volume slider never touches the mic's
  hardware gain (which goes up to +21 dB)
- `pipewire/.../99-block-source-volume.conf`: stops Vesktop's WebRTC gain control and Proton/Wine games from
  changing the mic's device volume

## systemd/user

- `mic-setup.service`: runs `mic-setup` whenever WirePlumber starts and at every login (the login screen's own
  WirePlumber turns the mic's hardware gain up)
- `nvibrant.service`: applies NVIDIA digital vibrance with nvibrant at login (the only place it runs)

## system/mullvad-tailscale

nftables rules that let Tailscale (tailnet ranges, MagicDNS at 100.100.100.100, and incoming
`tailscale0` traffic) bypass the Mullvad tunnel, using Mullvad's split-tunnel marks; everything
else stays on Mullvad. System files, so they're copied, not linked:

```sh
sudo install -Dm644 system/mullvad-tailscale/mullvad-tailscale.nft /etc/nftables.d/mullvad-tailscale.nft
sudo install -Dm644 system/mullvad-tailscale/mullvad-tailscale.service /etc/systemd/system/mullvad-tailscale.service
sudo systemctl daemon-reload
sudo systemctl enable --now mullvad-tailscale.service
```

Don't enable `nftables.service` alongside it: its `flush ruleset` wipes Mullvad's and Tailscale's tables.

## system/boot

The login screen in the desktop's style: `sddm/` is the hyprlock panel as an SDDM theme; the cat sleeps until the password is being checked. The panel is
on the monitor named in `theme.conf` (`MainMonitor`) and on whichever other monitor has the keyboard.

`install.sh` copies it in with the Waycat font, and makes `/var/lib/waycat`, a folder you own, where
`bin/wallpaper` keeps the blurred background so changing it needs no sudo:

```sh
system/boot/install.sh sddm        # undo-sddm goes back
```

Preview the login screen without logging out: `sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/waycat-mocha`.

## bin/mullvad-discord

Discord (via Cloudflare) blocks some Mullvad servers. `mullvad-discord setup` makes a Mullvad
custom list `discord-ok` with every Stockholm server and points Mullvad at it. The
`mullvad-discord.service` user unit watches the tunnel: on every connect it loads discord.com,
and on a 403 it drops that server from the list and reconnects. The list is refilled when fewer
than 3 servers are left. `mullvad-discord check` tests the current server, `reset` refills the list.
Set `MULLVAD_DISCORD_LOCATION` (default `se sto`) for another city.

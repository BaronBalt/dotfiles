#!/usr/bin/env bash
# The SDDM login screen in the desktop's style.
#   ./install.sh sddm        install and switch to it
#   ./install.sh undo-sddm   back to the previous theme
# Run as yourself; it asks for sudo.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
[[ $EUID -ne 0 ]] || { echo "run this without sudo" >&2; exit 1; }

FONT=$HOME/.local/share/fonts/Waycat.ttf
OLD_SDDM=catppuccin-mocha-mauve
SDDM_CONF=${SDDM_CONF:-/etc/sddm.conf}

put() { # copy the theme and the cat's font into place, owned by root
  local to=/usr/share/sddm/themes/waycat-mocha
  sudo rm -rf "$to"
  sudo install -d -m755 "$to"
  sudo install -m644 sddm/* "$FONT" "$to/"
}
background() { # yours, so bin/wallpaper can change the picture without sudo
  sudo install -d -m755 -o "$(id -un)" -g "$(id -gn)" /var/lib/waycat
  ../../bin/wallpaper sync
}
sddm_theme() {
  [[ -f /usr/share/sddm/themes/$1/Main.qml ]] || { echo "no SDDM theme $1" >&2; exit 1; }
  sudo sed -i "s/^Current=.*/Current=$1/" "$SDDM_CONF"
  grep -qx "Current=$1" "$SDDM_CONF" || { echo "could not set the theme in $SDDM_CONF" >&2; exit 1; }
  echo "SDDM theme: $1 (shows at the next logout or boot)"
}

case "${1:-}" in
  sddm)          put; background; sddm_theme waycat-mocha ;;
  undo-sddm)     sddm_theme "$OLD_SDDM" ;;
  *) sed -n '2,5s/^# \{0,1\}//p' install.sh; exit 1 ;;
esac

#!/usr/bin/env bash
# The SDDM login screen in the desktop's style.
#   ./install.sh sddm        install and switch to it
#   ./install.sh undo-sddm   back to the previous theme
# Run as yourself; it asks for sudo.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
[[ $EUID -ne 0 ]] || { echo "run this without sudo" >&2; exit 1; }

OLD_SDDM=catppuccin-mocha-mauve
SDDM_CONF=${SDDM_CONF:-/etc/sddm.conf}

put() { # copy a built theme into place, owned by root
  sudo rm -rf "$2/$1"
  sudo install -d -m755 "$2/$1"
  sudo install -m644 "build/$1"/* "$2/$1/"
}
sddm_theme() {
  [[ -f /usr/share/sddm/themes/$1/Main.qml ]] || { echo "no SDDM theme $1" >&2; exit 1; }
  sudo sed -i "s/^Current=.*/Current=$1/" "$SDDM_CONF"
  grep -qx "Current=$1" "$SDDM_CONF" || { echo "could not set the theme in $SDDM_CONF" >&2; exit 1; }
  echo "SDDM theme: $1 (shows at the next logout or boot)"
}

case "${1:-}" in
  sddm)          python3 build.py; put waycat-mocha /usr/share/sddm/themes; sddm_theme waycat-mocha ;;
  undo-sddm)     sddm_theme "$OLD_SDDM" ;;
  *) sed -n '2,5s/^# \{0,1\}//p' install.sh; exit 1 ;;
esac

#!/bin/sh
# Now playing line for the lock screen (hyprlock.conf). Kept out of the config
# because hyprlock reads $1, $2… there as its own variables.
playerctl metadata --format '{{status}}|{{artist}}|{{title}}' 2>/dev/null |
    awk -F'|' '$3 != "" { printf "%s  %s%s", ($1 == "Playing" ? "󰐊" : "󰏤"), ($2 != "" ? $2 " - " : ""), $3 }'

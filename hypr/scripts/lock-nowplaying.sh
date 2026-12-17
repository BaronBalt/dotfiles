#!/bin/sh
# Now playing line for the lock screen (hyprlock.conf). Kept out of the config
# because hyprlock reads $1, $2… there as its own variables.
# Fields are tab-separated: titles can contain "|".
tab=$(printf '\t')
playerctl metadata --format "{{status}}$tab{{artist}}$tab{{title}}" 2>/dev/null |
    # same title rules as the bar (quickshell/titles.js)
    awk -F'\t' '{ sub(/^Rive \| Watch \| /, "", $3) }
        $3 != "" { printf "%s  %s%s", ($1 == "Playing" ? "󰐊" : "󰏤"), ($2 != "" ? $2 " - " : ""), $3 }'

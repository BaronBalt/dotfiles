pragma Singleton
import QtQuick
import Quickshell

// Catppuccin Mocha, same values as waybar/style.css
Singleton {
    readonly property color base: "#1e1e2e"
    readonly property color mantle: "#181825"
    // frosted glass: see-through backgrounds that Hyprland blurs (hypr/cfg/rules.lua)
    readonly property color barBg: "#cc1e1e2e"      // base at 80%
    readonly property color panelBg: "#d9181825"    // mantle at 85%
    readonly property color surface1: "#45475a"
    readonly property color text: "#cdd6f4"
    readonly property color mauve: "#cba6f7"
    readonly property color lavender: "#b4befe"
    readonly property color red: "#f38ba8"
    readonly property color peach: "#fab387"
    readonly property color yellow: "#f9e2af"
    readonly property color green: "#a6e3a1"
    readonly property color blue: "#89b4fa"
    readonly property color teal: "#94e2d5"
    readonly property color surface0: "#313244"
    readonly property color overlay0: "#6c7086"
    readonly property color subtext0: "#a6adc8"

    function tempColor(c) {
        return c >= 80 ? red : c >= 65 ? peach : c >= 50 ? yellow : green;
    }

    readonly property string font: "JetBrainsMono Nerd Font Propo"
    readonly property int fontSize: 13
    readonly property int barHeight: 38
}

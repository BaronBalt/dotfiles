import QtQuick
import Quickshell
import Quickshell.Hyprland

// Workspaces of this bar's monitor only (waybar "all-outputs": false).
Row {
    id: root
    required property var screen
    readonly property var monitor: Hyprland.monitorFor(screen)

    readonly property var workspaces: Hyprland.workspaces.values
        .filter(ws => ws.id > 0 && ws.monitor === root.monitor)
        .sort((a, b) => a.id - b.id)

    height: Theme.barHeight

    // Hyprland is on the Lua config, where IPC dispatch takes a Lua expression
    // (the classic "workspace 5" form errors out), so ws.activate() can't be used.
    function appName(t) {
        const id = (t.wayland && t.wayland.appId) || (t.lastIpcObject && t.lastIpcObject.class) || "";
        const known = { "com.anthropic.Claude": "Claude", "discord": "Discord", "vesktop": "Discord",
                        "zen": "Zen", "kitty": "kitty", "spotify": "Spotify", "thunar": "Thunar" };
        if (known[id]) return known[id];
        const last = id.split(".").pop();   // org.gnome.Nautilus -> Nautilus
        return last ? last.charAt(0).toUpperCase() + last.slice(1) : "Window";
    }
    function windowLine(t) {
        const app = appName(t);
        let title = (t.title || "").replace(/\s+[-—|]\s+(Zen Browser|Mozilla Firefox|Discord)$/, "");
        if (title === app || title === "") return app;
        if (title.length > 60) title = title.slice(0, 59) + "…";
        return app + "  ·  " + title;
    }

    function focusWorkspace(target) {
        Hyprland.dispatch('hl.dsp.focus({ workspace = "' + target + '" })');
    }

    Repeater {
        model: root.workspaces

        Item {
            id: button
            required property var modelData
            readonly property var ws: modelData
            readonly property bool active: root.monitor && root.monitor.activeWorkspace === ws
            readonly property bool empty: ws.toplevels.values.length === 0

            implicitWidth: icon.implicitWidth + 10 + 5 // padding 0 5px + margin-left 5px
            height: parent.height

            BarText {
                id: icon
                x: 5 + 5
                anchors.verticalCenter: parent.verticalCenter
                text: button.ws.urgent ? "" : button.empty ? "" : ""
                color: button.ws.urgent ? Theme.red : button.active ? Theme.mauve : Theme.text
            }

            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.focusWorkspace(String(button.ws.id))

                // When the bar takes the keyboard (a dropdown opening), Qt sends it a
                // fake pointer entry at its top-left pixel, right where the first dot
                // sits. Only count the hover once the pointer is anywhere else.
                property bool real: false
                function check(x, y) { real = real || x !== 0 || y !== 0; }
                onEntered: check(mouseX, mouseY)
                onPositionChanged: m => check(m.x, m.y)
                onExited: real = false
            }

            // hover: list the windows on this workspace ("App  ·  title")
            Tooltip {
                target: button
                shown: hover.containsMouse && hover.real
                text: button.ws.toplevels.values.map(t => root.windowLine(t)).join("\n")
            }
        }
    }

    // Scroll anywhere on the workspace strip cycles this monitor's workspaces.
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => root.focusWorkspace(e.angleDelta.y > 0 ? "m-1" : "m+1")
    }
}

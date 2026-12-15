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
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.focusWorkspace(String(button.ws.id))
            }
        }
    }

    // Scroll anywhere on the workspace strip cycles this monitor's workspaces.
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => root.focusWorkspace(e.angleDelta.y > 0 ? "m-1" : "m+1")
    }
}

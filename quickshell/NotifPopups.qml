import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Notification pop-ups, top right under the bar, on the focused monitor only.
PanelWindow {
    id: win
    required property var bar
    screen: bar.screen

    readonly property bool focused: Hyprland.focusedMonitor !== null && Hyprland.focusedMonitor.name === bar.screen.name
    // hidden while the bell dropdown is open: the same notifications are listed there
    visible: focused && Notifs.popups.length > 0 && bar.openPanel !== "notifications"

    anchors { top: true; right: true }
    margins { top: 6; right: 6 }
    exclusionMode: ExclusionMode.Normal   // sit below the bar, reserve nothing
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notifications"
    color: "transparent"
    implicitWidth: 380
    implicitHeight: Math.max(1, col.implicitHeight)

    Column {
        id: col
        width: parent.width
        spacing: 6
        Repeater {
            model: Notifs.popups
            NotifCard {
                required property var modelData
                entry: modelData
                popup: true
            }
        }
    }
}

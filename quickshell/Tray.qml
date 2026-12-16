import QtQuick
import Quickshell.Services.SystemTray

// Tray button: a chevron that opens the tray dropdown (TrayPanel.qml).
Module {
    id: root
    property bool open: false
    readonly property int count: SystemTray.items.values.length

    visible: count > 0
    implicitWidth: visible ? label.implicitWidth + 10 : 0
    text: open ? "\u{f077}" : "\u{f078}"
    label.font.pixelSize: 11
    tooltip: open ? "" : count + " in tray"
}

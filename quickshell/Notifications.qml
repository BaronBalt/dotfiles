import QtQuick
import Quickshell

// Bell: notification count and do-not-disturb (Notifs.qml).
// Left click opens the dropdown, right click toggles do-not-disturb,
// middle click clears all notifications.
Module {
    readonly property int count: Notifs.count
    readonly property bool dnd: Notifs.dnd

    text: (dnd ? "\u{f009b}" : count > 0 ? "\u{f009e}" : "\u{f009a}") + (count > 0 ? " " + count : "")
    label.color: hovered ? Theme.mauve : dnd ? Theme.overlay0 : count > 0 ? Theme.mauve : Theme.text
    tooltip: (count === 0 ? "No notifications" : count === 1 ? "1 notification" : count + " notifications")
        + (dnd ? "\nDo not disturb is on" : "")
}

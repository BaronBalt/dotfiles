import QtQuick
import Quickshell

// Dropdown under the bell: notification history, clear all, do not disturb.
Dropdown {
    id: panel
    name: "notifications"
    alignRight: true
    panelWidth: 380

    component Divider: Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

    // ── header ──
    Item {
        width: parent.width
        height: 22
        BarText {
            anchors.verticalCenter: parent.verticalCenter
            text: "\u{f009a}  Notifications"
            color: Theme.mauve
            font.weight: Font.Bold
        }
        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: clear.implicitWidth + 20
            height: 22
            readonly property bool active: Notifs.count > 0
            color: ca.containsMouse && active ? Theme.red : Theme.surface0
            BarText {
                id: clear
                anchors.centerIn: parent
                text: "Clear all"
                font.pixelSize: 12
                color: !parent.active ? Theme.overlay0 : ca.containsMouse ? Theme.mantle : Theme.text
            }
            MouseArea {
                id: ca
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: parent.active ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: Notifs.clearAll()
            }
        }
    }

    Divider {}

    Item {
        width: parent.width
        height: 18
        BarText {
            anchors.verticalCenter: parent.verticalCenter
            text: "Do not disturb"
            color: Theme.subtext0
            font.pixelSize: 12
        }
        Toggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: Notifs.dnd
            onToggled: Notifs.toggleDnd()
        }
    }

    Divider {}

    // ── empty ──
    Column {
        visible: Notifs.count === 0
        width: parent.width
        spacing: 6
        topPadding: 6
        bottomPadding: 6
        BarText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "\u{f009a}"
            font.pixelSize: 56
            color: Theme.surface1
        }
        BarText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "No notifications"
            color: Theme.overlay0
            font.pixelSize: 12
        }
    }

    // ── history ──
    Flickable {
        visible: Notifs.count > 0
        width: parent.width
        height: Math.min(contentHeight, 600)
        contentHeight: list.implicitHeight
        clip: true
        Column {
            id: list
            width: parent.width
            spacing: 6
            Repeater {
                model: Notifs.list
                NotifCard {
                    required property var modelData
                    entry: modelData
                }
            }
        }
    }
}

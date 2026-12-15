import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Services.SystemTray

// Collapsed tray: a chevron button; click it to slide the tray icons out to
// its left. On an icon: left click activates, right click opens its menu,
// middle click secondary action, scroll passes through.
Item {
    id: root
    required property var bar
    property bool expanded: false
    readonly property int count: SystemTray.items.values.length

    visible: count > 0
    implicitWidth: visible ? drawer.width + button.implicitWidth : 0
    implicitHeight: Theme.barHeight

    // qs ipc call tray-DP-2 toggle
    IpcHandler {
        target: "tray-" + root.bar.screen.name
        function toggle(): void { root.expanded = !root.expanded; }
    }

    // icons, clipped while sliding
    Item {
        id: drawer
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        width: root.expanded ? row.implicitWidth + 10 : 0
        clip: true
        Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        Row {
            id: row
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            opacity: root.expanded ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }

            Repeater {
                model: SystemTray.items

                IconImage {
                    id: icon
                    required property SystemTrayItem modelData
                    source: modelData.icon
                    implicitSize: 16

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: m => {
                            const item = icon.modelData;
                            if (m.button === Qt.LeftButton && !item.onlyMenu) {
                                item.activate();
                            } else if (m.button === Qt.MiddleButton) {
                                item.secondaryActivate();
                            } else if (item.hasMenu) {
                                const p = icon.mapToItem(null, 0, icon.height);
                                item.display(root.bar, p.x, Theme.barHeight);
                            }
                        }
                        onWheel: w => icon.modelData.scroll(w.angleDelta.y, false)
                    }
                }
            }
        }
    }

    Module {
        id: button
        anchors.left: drawer.right
        // chevron points the way the drawer will move
        text: root.expanded ? "" : ""
        label.font.pixelSize: 11
        tooltip: root.expanded ? "" : root.count + " in tray"
        onClicked: root.expanded = !root.expanded
    }
}

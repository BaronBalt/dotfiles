import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

// Windows-style tray overflow: a small grid of tray icons under the chevron.
// Left click activates, right click opens the app's menu below the icon (the
// dropdown stays open under it), middle click is the secondary action, scroll
// passes through. Hover shows the app's name.
Dropdown {
    id: panel
    name: "tray"
    alignCenter: true

    readonly property int cols: Math.max(1, Math.min(4, SystemTray.items.values.length))
    readonly property int cell: 28
    padding: 5
    panelWidth: cols * cell + (cols - 1) * 2 + 2 * padding

    // the app menu currently open (right click); the dropdown stays open under it
    QsMenuAnchor {
        id: menu
        onVisibleChanged: panel.holdOpen = visible
    }
    onOpenChanged: if (!open && menu.visible) menu.close()

    Grid {
        columns: panel.cols
        spacing: 2

        Repeater {
            model: SystemTray.items

            Rectangle {
                id: cell
                required property SystemTrayItem modelData
                width: panel.cell
                height: panel.cell
                color: area.containsMouse ? Theme.surface0 : "transparent"

                IconImage {
                    anchors.centerIn: parent
                    source: cell.modelData.icon
                    implicitSize: 16
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: m => {
                        const item = cell.modelData;
                        if (m.button === Qt.MiddleButton) {
                            item.secondaryActivate();
                        } else if (m.button === Qt.LeftButton && !item.onlyMenu) {
                            panel.close();
                            item.activate();
                        } else if (item.hasMenu) {
                            menu.menu = item.menu;
                            menu.anchor.item = cell;
                            menu.anchor.rect.y = cell.height;
                            menu.open();
                        }
                    }
                    onWheel: w => cell.modelData.scroll(w.angleDelta.y, false)
                }

                Tooltip {
                    target: cell
                    text: cell.modelData.tooltipTitle || cell.modelData.title || cell.modelData.id
                    shown: area.containsMouse
                }
            }
        }
    }
}

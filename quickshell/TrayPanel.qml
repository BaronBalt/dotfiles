import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

// Windows-style tray overflow: a small grid of tray icons under the chevron.
// Left click activates, right click opens the app's menu, middle click is the
// secondary action, scroll passes through. Hover shows the app's name.
Dropdown {
    id: panel
    name: "tray"
    alignCenter: true

    readonly property int cols: Math.max(1, Math.min(4, SystemTray.items.values.length))
    panelWidth: cols * 36 + (cols - 1) * 4 + 28

    Grid {
        columns: panel.cols
        spacing: 4

        Repeater {
            model: SystemTray.items

            Rectangle {
                id: cell
                required property SystemTrayItem modelData
                width: 36
                height: 36
                color: area.containsMouse ? Theme.surface0 : "transparent"

                IconImage {
                    anchors.centerIn: parent
                    source: cell.modelData.icon
                    implicitSize: 18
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
                            // open the menu from the bar under the chevron: one opened
                            // inside the dropdown would close along with it
                            panel.close();
                            const p = panel.target.mapToItem(null, 0, 0);
                            item.display(panel.bar, p.x, Theme.barHeight);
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

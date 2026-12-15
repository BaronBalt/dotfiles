import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Shared frame for bar dropdowns: slides down from under `target`, one open per
// bar at a time (bar.openPanel), closes on click outside or Esc.
// Also toggleable from a shell: qs ipc call <name>-<monitor> toggle
PopupWindow {
    id: dd
    required property Item target
    required property var bar
    required property string name
    property bool alignRight: false
    property bool alignCenter: false
    property int panelWidth: 380
    default property alias content: col.data

    readonly property bool open: bar.openPanel === name
    signal keyPressed(var event)   // keys other than Esc, for panels with keyboard control
    function toggle() { bar.openPanel = open ? "" : name; }
    function close() { if (open) bar.openPanel = ""; }

    anchor.item: target
    anchor.rect.y: target.height
    anchor.rect.width: target.width
    anchor.rect.height: 1
    anchor.edges: Edges.Top | (alignCenter ? 0 : alignRight ? Edges.Right : Edges.Left)
    anchor.gravity: Edges.Bottom | (alignCenter ? 0 : alignRight ? Edges.Left : Edges.Right)

    implicitWidth: panelWidth
    implicitHeight: frame.implicitHeight
    color: "transparent"
    // stay mapped while the close animation plays (a timer, because binding
    // visibility to the frame's position loops through its layout)
    visible: open || closing.running

    Timer { id: closing; interval: 240 }

    IpcHandler {
        target: dd.name + "-" + dd.bar.screen.name
        function toggle(): void { dd.toggle(); }
    }

    // The bar switches to taking the keyboard when a dropdown opens (Bar.qml);
    // starting the grab in the same instant gets it cancelled, so wait a beat.
    property bool grabReady: false
    Timer { id: grabDelay; interval: 120; onTriggered: dd.grabReady = dd.open }
    onOpenChanged: {
        grabReady = false;
        if (open) grabDelay.restart();
        else closing.restart();
    }

    HyprlandFocusGrab {
        windows: [dd, dd.bar]
        active: dd.open && dd.grabReady
        onCleared: dd.close()
    }

    Item {
        anchors.fill: parent
        clip: true

        Rectangle {
            id: frame
            width: parent.width
            implicitHeight: col.implicitHeight + 28
            height: implicitHeight
            y: dd.open ? 0 : -height
            opacity: dd.open ? 1 : 0
            color: Theme.mantle
            border.color: Theme.surface1
            border.width: 1

            Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 180 } }

            focus: dd.open
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) {
                    dd.close();
                    e.accepted = true;
                } else {
                    dd.keyPressed(e);
                }
            }

            Column {
                id: col
                x: 14; y: 14
                width: parent.width - 28
                spacing: 12
            }
        }
    }
}

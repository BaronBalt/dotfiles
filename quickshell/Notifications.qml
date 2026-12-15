import QtQuick
import Quickshell
import Quickshell.Io

// swaync bell: unread count, do-not-disturb state.
// Left click opens the swaync panel, right click toggles do-not-disturb,
// middle click clears all notifications.
Module {
    id: root
    property int count: 0
    property bool dnd: false

    text: (dnd ? "\u{f009b}" : count > 0 ? "\u{f009e}" : "\u{f009a}") + (count > 0 ? " " + count : "")
    label.color: hovered ? Theme.mauve : dnd ? Theme.overlay0 : count > 0 ? Theme.mauve : Theme.text
    tooltip: (count === 0 ? "No notifications" : count === 1 ? "1 notification" : count + " notifications")
        + (dnd ? "\nDo not disturb is on" : "")

    // swaync pushes a JSON line whenever the count or DND state changes
    Process {
        id: watch
        running: true
        command: ["swaync-client", "-swb"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const d = JSON.parse(line);
                    root.count = parseInt(d.text) || 0;
                    root.dnd = String(d.alt).startsWith("dnd");
                } catch (e) {}
            }
        }
        // swaync restarted or wasn't up yet: try again shortly
        onExited: retry.start()
    }
    Timer {
        id: retry
        interval: 3000
        onTriggered: watch.running = true
    }

    onClicked: m => {
        if (m.button === Qt.LeftButton) Quickshell.execDetached(["swaync-client", "-t", "-sw"]);
        else if (m.button === Qt.RightButton) Quickshell.execDetached(["swaync-client", "-d", "-sw"]);
        else Quickshell.execDetached(["swaync-client", "-C", "-sw"]);
    }
}

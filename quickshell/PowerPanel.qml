import QtQuick
import Quickshell
import Quickshell.Io

// Dropdown under the power button. Lock and Suspend run on one click;
// Logout, Reboot and Shutdown need a second click within 4 seconds.
// Keyboard: Up/Down (or k/j, Tab) to move, Enter to choose (twice to confirm), Esc to close.
Dropdown {
    id: panel
    name: "power"
    alignRight: true
    panelWidth: 240

    property string armed: ""      // action waiting for its confirming click
    property string uptime: ""
    property int sel: 0            // keyboard selection

    onKeyPressed: e => {
        const n = actions.length;
        if (e.key === Qt.Key_Down || e.key === Qt.Key_J || e.key === Qt.Key_Tab) sel = (sel + 1) % n;
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_K || e.key === Qt.Key_Backtab) sel = (sel + n - 1) % n;
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) run(actions[sel]);
        else return;
        e.accepted = true;
    }

    readonly property var actions: [
        { id: "lock",     icon: "\u{f033e}", label: "Lock",     confirm: false, color: Theme.text,
          cmd: ["sh", "-c", "pidof hyprlock || hyprlock"] },
        { id: "logout",   icon: "\u{f0343}", label: "Log out",  confirm: true,  color: Theme.text,
          cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"] },
        { id: "suspend",  icon: "\u{f04b2}", label: "Suspend",  confirm: false, color: Theme.text,
          cmd: ["systemctl", "suspend"] },
        { id: "reboot",   icon: "\u{f0709}", label: "Reboot",   confirm: true,  color: Theme.peach,
          cmd: ["systemctl", "reboot"] },
        { id: "shutdown", icon: "\u{f0425}", label: "Shut down", confirm: true, color: Theme.red,
          cmd: ["systemctl", "poweroff"] }
    ]

    function run(a) {
        if (a.confirm && armed !== a.id) {
            armed = a.id;
            disarm.restart();
            return;
        }
        armed = "";
        close();
        Quickshell.execDetached(a.cmd);
    }

    Timer { id: disarm; interval: 4000; onTriggered: panel.armed = "" }

    FileView { id: up; path: "/proc/uptime"; blockLoading: true }
    onOpenChanged: {
        armed = "";
        sel = 0;
        if (!open) return;
        up.reload();
        const s = Math.floor(parseFloat(up.text()));
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        uptime = "up " + (d ? d + "d " : "") + (d || h ? h + "h " : "") + m + "m";
    }

    // ── header ──
    Item {
        width: parent.width
        height: t.implicitHeight
        BarText { id: t; text: "⏻  Session"; color: Theme.mauve; font.weight: Font.Bold }
        BarText {
            anchors.right: parent.right
            text: panel.uptime
            color: Theme.subtext0
            font.pixelSize: 12
        }
    }

    Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

    // ── actions ──
    Column {
        width: parent.width
        spacing: 2

        Repeater {
            model: panel.actions

            Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool isArmed: panel.armed === modelData.id
                width: parent.width
                height: 32
                color: isArmed ? Qt.rgba(modelData.color.r, modelData.color.g, modelData.color.b, 0.18)
                     : area.containsMouse || panel.sel === index ? Theme.surface0 : "transparent"

                BarText {
                    id: icon
                    x: 10
                    width: 22
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.icon
                    font.pixelSize: 16
                    color: row.isArmed || area.containsMouse || panel.sel === row.index ? row.modelData.color : Theme.subtext0
                }
                BarText {
                    anchors.left: icon.right
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.isArmed ? "Click again to " + row.modelData.label.toLowerCase() : row.modelData.label
                    color: row.isArmed ? row.modelData.color : Theme.text
                    font.pixelSize: 12
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: panel.sel = row.index
                    onClicked: panel.run(row.modelData)
                }
            }
        }
    }
}

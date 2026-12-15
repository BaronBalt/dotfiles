import QtQuick
import Quickshell
import Quickshell.Io

// Dropdown under the power button. Lock and Suspend run on one click;
// Logout, Reboot and Shutdown need a second click within 4 seconds.
Dropdown {
    id: panel
    name: "power"
    alignRight: true
    panelWidth: 240

    property string armed: ""      // action waiting for its confirming click
    property string uptime: ""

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
                readonly property bool isArmed: panel.armed === modelData.id
                width: parent.width
                height: 32
                color: isArmed ? Qt.rgba(modelData.color.r, modelData.color.g, modelData.color.b, 0.18)
                     : area.containsMouse ? Theme.surface0 : "transparent"

                BarText {
                    id: icon
                    x: 10
                    width: 22
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.icon
                    font.pixelSize: 16
                    color: row.isArmed || area.containsMouse ? row.modelData.color : Theme.subtext0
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
                    onClicked: panel.run(row.modelData)
                }
            }
        }
    }
}

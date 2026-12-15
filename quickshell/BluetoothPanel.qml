import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Dropdown under the bluetooth icon: power, paired devices (click to
// connect/disconnect), and a scan for new ones (click to pair).
// Forgetting devices is left to blueman (footer button) so it can't be misclicked.
Dropdown {
    id: panel
    name: "bluetooth"
    alignRight: true
    panelWidth: 320

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter !== null && adapter.enabled
    readonly property var devices: adapter ? adapter.devices.values : []
    readonly property var paired: devices.filter(d => d.paired)
        .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
    readonly property bool scanning: adapter !== null && adapter.discovering
    // BlueZ keeps scan results cached after a scan ends, so only list them while
    // scanning. Unnamed devices only report their address; hide those too.
    readonly property var found: !scanning ? [] : devices.filter(d => !d.paired && d.deviceName !== "" && d.name.replace(/-/g, ":") !== d.address)

    // don't leave the radio scanning after the panel closes
    onOpenChanged: if (!open && adapter && adapter.discovering) adapter.discovering = false

    component Divider: Rectangle { width: parent.width; height: 1; color: Theme.surface0 }
    component SectionLabel: BarText { color: Theme.subtext0; font.pixelSize: 12 }

    // ── header ──
    Item {
        width: parent.width
        height: title.implicitHeight
        BarText { id: title; text: "  Bluetooth"; color: Theme.blue; font.weight: Font.Bold }
        BarText {
            anchors.left: title.right; anchors.leftMargin: 10
            text: panel.adapter ? panel.adapter.name : "No adapter"
            color: Theme.subtext0
        }
        Toggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: panel.adapter !== null
            checked: panel.on
            accent: Theme.blue
            onToggled: panel.adapter.enabled = !panel.adapter.enabled
        }
    }

    BarText {
        visible: !panel.on
        text: panel.adapter && panel.adapter.state === BluetoothAdapterState.Blocked ? "Blocked by rfkill" : "Bluetooth is off"
        color: Theme.overlay0
        font.pixelSize: 12
    }

    // ── paired ──
    Column {
        visible: panel.on
        width: parent.width
        spacing: 6

        Divider {}
        SectionLabel { text: "Devices" }
        SectionLabel {
            visible: panel.paired.length === 0
            text: "No paired devices"
            color: Theme.overlay0
        }
        Repeater {
            model: panel.paired
            BtDeviceRow { required property var modelData; device: modelData }
        }
    }

    // ── scan ──
    Column {
        visible: panel.on
        width: parent.width
        spacing: 6

        Divider {}
        Item {
            width: parent.width
            height: scanBtn.implicitHeight
            SectionLabel { text: "Other devices" }
            IconButton {
                id: scanBtn
                anchors.right: parent.right
                text: panel.adapter && panel.adapter.discovering ? "\u{f04db}  Stop" : "\u{f0349}  Scan"
                font.pixelSize: 12
                normalColor: panel.adapter && panel.adapter.discovering ? Theme.yellow : Theme.subtext0
                onClicked: panel.adapter.discovering = !panel.adapter.discovering
            }
        }
        SectionLabel {
            visible: panel.found.length === 0
            text: panel.adapter && panel.adapter.discovering ? "Searching…" : "Scan to find new devices"
            color: Theme.overlay0
        }
        Repeater {
            model: panel.found
            BtDeviceRow { required property var modelData; device: modelData }
        }
    }

    Divider {}

    Item {
        width: parent.width
        height: more.implicitHeight
        IconButton {
            id: more
            anchors.right: parent.right
            text: "\u{f0493}  blueman"
            font.pixelSize: 12
            normalColor: Theme.subtext0
            onClicked: {
                panel.close();
                Quickshell.execDetached(["blueman-manager"]);
            }
        }
    }
}

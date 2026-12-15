import QtQuick
import Quickshell.Bluetooth

// One device. Paired: click to connect/disconnect. Unpaired: click to pair,
// then it's trusted and connected automatically.
Rectangle {
    id: row
    required property var device
    readonly property var d: device
    readonly property bool busy: d.state === BluetoothDeviceState.Connecting
        || d.state === BluetoothDeviceState.Disconnecting || d.pairing

    width: parent ? parent.width : 0
    height: 40
    color: area.containsMouse ? Theme.surface0 : "transparent"

    function glyph(icon) {
        if (/headset|headphone/.test(icon)) return "\u{f02cb}";
        if (/audio|speaker/.test(icon)) return "\u{f04c3}";
        if (/mouse/.test(icon)) return "\u{f037d}";
        if (/keyboard/.test(icon)) return "\u{f030c}";
        if (/gaming|joystick/.test(icon)) return "\u{f0eb5}";
        if (/phone/.test(icon)) return "\u{f03f2}";
        if (/computer/.test(icon)) return "\u{f0379}";
        return "\u{f00af}";
    }

    function status() {
        if (d.pairing) return "Pairing…";
        switch (d.state) {
            case BluetoothDeviceState.Connecting: return "Connecting…";
            case BluetoothDeviceState.Disconnecting: return "Disconnecting…";
            case BluetoothDeviceState.Connected:
                return "Connected" + (d.batteryAvailable ? "  ·  \u{f0079} " + Math.round(d.battery * 100) + "%" : "");
        }
        return d.paired ? "Not connected" : "Click to pair";
    }

    Connections {
        target: row.d
        function onPairedChanged() {
            if (row.d.paired) {
                row.d.trusted = true;
                row.d.connect();
            }
        }
    }

    BarText {
        id: icon
        x: 8
        width: 22
        anchors.verticalCenter: parent.verticalCenter
        text: row.glyph(row.d.icon)
        font.pixelSize: 16
        color: row.d.connected ? Theme.blue : Theme.subtext0
    }

    Column {
        anchors.left: icon.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter

        BarText {
            width: parent.width
            text: row.d.name || row.d.deviceName || row.d.address
            elide: Text.ElideRight
            font.pixelSize: 12
            color: row.d.connected ? Theme.text : Theme.subtext0
        }
        BarText {
            text: row.status()
            font.pixelSize: 11
            font.weight: Font.Medium
            color: row.busy ? Theme.yellow : row.d.connected ? Theme.green : Theme.overlay0
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: row.busy ? Qt.BusyCursor : Qt.PointingHandCursor
        onClicked: {
            if (row.busy) return;
            if (!row.d.paired) row.d.pair();
            else if (row.d.connected) row.d.disconnect();
            else row.d.connect();
        }
    }
}

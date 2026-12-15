import QtQuick
import Quickshell
import Quickshell.Bluetooth

Module {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var connected: adapter ? adapter.devices.values.filter(d => d.connected) : []

    text: ""
    tooltip: {
        if (!adapter) return "No bluetooth adapter";
        let s = adapter.name + "\t" + adapter.adapterId + "\n\n" + connected.length + " connected";
        if (connected.length > 0) {
            s += "\n";
            for (const d of connected)
                s += "\n" + d.name + "\t" + d.address + (d.batteryAvailable ? "\t" + Math.round(d.battery * 100) + "%" : "");
        }
        return s;
    }

    // left click (dropdown) / right click (blueman) are wired up in Bar.qml
}

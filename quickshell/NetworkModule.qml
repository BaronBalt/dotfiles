import QtQuick
import Quickshell
import Quickshell.Networking

// Network icon: ethernet, or Wi-Fi signal bars when on Wi-Fi; crossed out when offline.
Module {
    id: root
    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifiDev: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifi: wifiDev ? (wifiDev.networks.values.find(n => n.connected) ?? null) : null

    function signal(n) { const s = n.signalStrength; return Math.round(s > 1 ? s : s * 100); }

    text: {
        if (wired) return "\u{f0200}";
        if (wifi) {
            const s = signal(wifi);
            return s > 75 ? "\u{f0928}" : s > 50 ? "\u{f0925}" : s > 25 ? "\u{f0922}" : "\u{f091f}";
        }
        return wifiDev ? "\u{f092e}" : "\u{f0202}";
    }
    label.color: hovered ? Theme.mauve : (wired || wifi) ? Theme.text : Theme.overlay0
    tooltip: {
        let s = wired ? (wired.network && wired.network.name !== wired.name ? wired.network.name : "Wired") + "\t" + wired.name
              : wifi ? wifi.name + "\t" + signal(wifi) + "%"
              : "Not connected";
        if (wired || wifi)
            s += "\n\n\u{f0045} " + NetStats.rate(NetStats.rx) + "\t\u{f005d} " + NetStats.rate(NetStats.tx);
        return s;
    }
}

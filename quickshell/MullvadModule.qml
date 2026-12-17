import QtQuick

// Mullvad VPN shield: locked when connected, outline while connecting, crossed
// out when off, red when Mullvad is blocking traffic. Hidden without Mullvad.
Module {
    id: root
    visible: Mullvad.available
    readonly property bool alarm: Mullvad.state === "error" || Mullvad.lockedDown

    text: alarm ? "\u{f0ecc}" : Mullvad.up ? "\u{f099d}" : Mullvad.busy ? "\u{f0499}" : "\u{f099e}"
    label.color: hovered ? Theme.mauve : alarm ? Theme.red : Mullvad.busy ? Theme.yellow
        : Mullvad.up ? Theme.text : Theme.overlay0
    tooltip: {
        const l = Mullvad.location;
        if (Mullvad.state === "error") return "Mullvad VPN\t" + (Mullvad.blocking ? "Blocking" : "Error") + "\n\n" + Mullvad.errorText;
        if (Mullvad.up && l) return "Mullvad VPN\tConnected\n\n" + [l.city, l.country].filter(x => x).join(", ")
            + (l.hostname ? "\n" + l.hostname : "") + (l.ipv4 ? "\t" + l.ipv4 : "");
        if (Mullvad.busy) return "Mullvad VPN\t" + (Mullvad.state === "connecting" ? "Connecting…" : "Disconnecting…");
        return "Mullvad VPN\t" + (Mullvad.lockedDown ? "Off, blocking" : "Off")
            + (!Mullvad.loggedIn ? "\n\nThis device is logged out" : "");
    }

    // left click (dropdown) / right click (Mullvad app) are wired up in Bar.qml
}

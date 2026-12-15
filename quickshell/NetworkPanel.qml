import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// Dropdown under the network icon: the active connection's details, live
// traffic, Wi-Fi networks (only when there's a Wi-Fi card) and Tailscale with
// the other devices in the tailnet. Click an address or device to copy its IP.
Dropdown {
    id: panel
    name: "network"
    alignRight: true
    panelWidth: 380

    property var info: null                 // scripts/netinfo.sh snapshot
    readonly property var iface: info ? info.iface : null
    readonly property var ts: info ? info.tailscale : null
    property string copied: ""              // value just copied, for feedback

    readonly property var devices: Networking.devices.values
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.name === (iface ? iface.dev : "")) ?? null
    readonly property var wifiDev: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wifiNets: wifiDev ? wifiDev.networks.values.filter(n => n.name !== "")
        .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)) : []

    // Wi-Fi password entry: keys arrive through the bar (see Bar.qml keyRouter)
    property var pskFor: null
    property string psk: ""
    property string failed: ""

    Process {
        id: poll
        command: [Quickshell.shellDir + "/scripts/netinfo.sh"]
        stdout: StdioCollector {
            onStreamFinished: { try { panel.info = JSON.parse(this.text); } catch (e) {} }
        }
    }
    Timer {
        interval: 5000
        running: panel.open
        repeat: true
        triggeredOnStart: true
        onTriggered: poll.running = true
    }
    onOpenChanged: {
        if (open) poll.running = true;
        pskFor = null;
        psk = "";
        failed = "";
        if (wifiDev) wifiDev.scannerEnabled = open;
    }

    function copy(v) {
        Quickshell.execDetached(["wl-copy", v]);
        copied = v;
        copiedReset.restart();
    }
    Timer { id: copiedReset; interval: 1500; onTriggered: panel.copied = "" }

    function signal(n) { const s = n.signalStrength; return Math.round(s > 1 ? s : s * 100); }
    function secured(n) { return n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe; }
    function ago(iso) {
        const s = (Date.now() - Date.parse(iso)) / 1000;
        if (!(s > 0) || s > 1e9) return "";
        if (s < 3600) return Math.max(1, Math.round(s / 60)) + "m ago";
        if (s < 86400) return Math.round(s / 3600) + "h ago";
        return Math.round(s / 86400) + "d ago";
    }
    function osIcon(os) {
        switch (os) {
            case "linux": return "\u{f033d}";
            case "windows": return "\u{f05b3}";
            case "macOS": return "\u{f0035}";
            case "iOS": return "\u{f0035}";
            case "android": return "\u{f0032}";
        }
        return "\u{f0379}";
    }

    function clickNetwork(n) {
        failed = "";
        if (n.connected) n.disconnect();
        else if (n.known || !secured(n)) n.connect();
        else { pskFor = n; psk = ""; }
    }

    onKeyPressed: e => {
        if (!pskFor) return;
        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
            if (psk.length >= 8) { pskFor.connectWithPsk(psk); pskFor = null; psk = ""; }
        } else if (e.key === Qt.Key_Backspace) {
            psk = psk.slice(0, -1);
        } else if (e.text && e.text.length === 1 && e.text >= " ") {
            psk += e.text;
        } else return;
        e.accepted = true;
    }

    component Divider: Rectangle { width: parent.width; height: 1; color: Theme.surface0 }
    component SectionLabel: BarText { color: Theme.subtext0; font.pixelSize: 12 }

    // label: value row; click copies the value
    component InfoRow: Item {
        id: ir
        property string label
        property string value
        width: parent.width
        height: 20
        visible: value !== ""
        BarText {
            text: ir.label
            color: Theme.overlay0
            font.pixelSize: 12
            anchors.verticalCenter: parent.verticalCenter
        }
        BarText {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - 90)
            elide: Text.ElideLeft
            horizontalAlignment: Text.AlignRight
            text: panel.copied === ir.value ? "Copied" : ir.value
            color: panel.copied === ir.value ? Theme.green : ma.containsMouse ? Theme.mauve : Theme.text
            font.pixelSize: 12
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: panel.copy(ir.value.split(/,? /)[0])
        }
    }

    // ── header ──
    Item {
        width: parent.width
        height: title.implicitHeight
        BarText { id: title; text: "\u{f0318}  Network"; color: Theme.mauve; font.weight: Font.Bold }
        BarText {
            anchors.right: parent.right
            text: {
                switch (Networking.connectivity) {
                    case NetworkConnectivity.Full: return "Online";
                    case NetworkConnectivity.Limited: return "Limited";
                    case NetworkConnectivity.Portal: return "Sign-in required";
                    case NetworkConnectivity.None: return "Offline";
                }
                return panel.iface ? "Connected" : "Offline";
            }
            color: Networking.connectivity === NetworkConnectivity.Full || (panel.iface && Networking.connectivity === NetworkConnectivity.Unknown)
                ? Theme.green : Theme.peach
            font.pixelSize: 12
        }
    }

    Divider {}

    // ── active connection ──
    Column {
        width: parent.width
        spacing: 2

        Item {
            width: parent.width
            height: 22
            BarText {
                text: !panel.iface ? "Not connected"
                    : (panel.wired ? "\u{f0200}  " : "\u{f05a9}  ") + (panel.iface.connection || panel.iface.dev)
                color: Theme.text
                font.pixelSize: 13
                font.weight: Font.Bold
            }
        }
        InfoRow {
            label: "Link"
            value: !panel.iface ? "" : panel.iface.dev + (panel.iface.speed > 0
                ? "  ·  " + (panel.iface.speed >= 1000 ? panel.iface.speed / 1000 + " Gb/s" : panel.iface.speed + " Mb/s")
                  + (panel.iface.duplex === "full" ? " full duplex" : panel.iface.duplex ? " " + panel.iface.duplex + " duplex" : "")
                : "")
        }
        InfoRow { label: "IPv4"; value: panel.iface ? panel.iface.ipv4.join(", ") : "" }
        InfoRow { label: "Gateway"; value: panel.iface ? panel.iface.gateway : "" }
        InfoRow { label: "DNS"; value: panel.iface ? panel.iface.dns.join(", ") : "" }
        InfoRow { label: "IPv6"; value: panel.iface && panel.iface.ipv6.length ? panel.iface.ipv6[0] : "" }
        InfoRow { label: "MAC"; value: panel.iface ? panel.iface.mac : "" }
    }

    // ── traffic ──
    Column {
        width: parent.width
        spacing: 6
        visible: NetStats.iface !== ""

        Divider {}
        Item {
            width: parent.width
            height: 18
            BarText {
                text: "\u{f0045} " + NetStats.rate(NetStats.rx)
                color: Theme.mauve
                font.pixelSize: 12
                font.weight: Font.Bold
            }
            BarText {
                x: 120
                text: "\u{f005d} " + NetStats.rate(NetStats.tx)
                color: Theme.teal
                font.pixelSize: 12
                font.weight: Font.Bold
            }
        }
        Item {
            width: parent.width
            height: 46
            // both lines share a scale so they compare honestly
            readonly property real peak: Math.max(1, ...NetStats.rxHist, ...NetStats.txHist)
            Sparkline {
                anchors.fill: parent
                values: NetStats.rxHist.map(v => v / parent.peak)
                lineColor: Theme.mauve
            }
            Sparkline {
                anchors.fill: parent
                values: NetStats.txHist.map(v => v / parent.peak)
                lineColor: Theme.teal
            }
            BarText {
                anchors.right: parent.right
                anchors.top: parent.top
                text: NetStats.rate(parent.peak)
                color: Theme.overlay0
                font.pixelSize: 10
            }
        }
        BarText {
            text: "\u{f0045} " + NetStats.size(NetStats.rxTotal) + "   \u{f005d} " + NetStats.size(NetStats.txTotal) + "  since boot"
            color: Theme.overlay0
            font.pixelSize: 11
        }
    }

    // ── Wi-Fi (only with a Wi-Fi card) ──
    Column {
        width: parent.width
        spacing: 6
        visible: panel.wifiDev !== null

        Divider {}
        Item {
            width: parent.width
            height: 18
            SectionLabel { text: "Wi-Fi" + (Networking.wifiHardwareEnabled ? "" : "  ·  blocked by switch") }
            Toggle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: Networking.wifiEnabled
                onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
            }
        }
        SectionLabel {
            visible: Networking.wifiEnabled && panel.wifiNets.length === 0
            text: "Scanning…"
            color: Theme.overlay0
        }
        BarText {
            visible: panel.failed !== ""
            text: panel.failed
            color: Theme.red
            font.pixelSize: 12
        }

        Flickable {
            width: parent.width
            height: Math.min(contentHeight, 240)
            contentHeight: nets.implicitHeight
            clip: true
            visible: Networking.wifiEnabled
            Column {
                id: nets
                width: parent.width
                Repeater {
                    model: panel.wifiNets
                    Column {
                        id: net
                        required property var modelData
                        readonly property var n: modelData
                        width: nets.width

                        Connections {
                            target: net.n
                            function onConnectionFailed(reason) {
                                panel.failed = net.n.name + ": " + ConnectionFailReason.toString(reason);
                                if (reason === ConnectionFailReason.NoSecrets) { panel.pskFor = net.n; panel.psk = ""; }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 34
                            color: na.containsMouse ? Theme.surface0 : "transparent"
                            BarText {
                                id: bars
                                x: 8
                                width: 22
                                anchors.verticalCenter: parent.verticalCenter
                                readonly property int s: panel.signal(net.n)
                                text: s > 75 ? "\u{f0928}" : s > 50 ? "\u{f0925}" : s > 25 ? "\u{f0922}" : "\u{f091f}"
                                font.pixelSize: 15
                                color: net.n.connected ? Theme.mauve : Theme.subtext0
                            }
                            Column {
                                anchors.left: bars.right
                                anchors.leftMargin: 8
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                BarText {
                                    width: parent.width
                                    text: net.n.name + (panel.secured(net.n) ? "  \u{f033e}" : "")
                                    elide: Text.ElideRight
                                    font.pixelSize: 12
                                    color: net.n.connected ? Theme.text : Theme.subtext0
                                }
                                BarText {
                                    text: net.n.stateChanging
                                        ? (net.n.state === ConnectionState.Disconnecting ? "Disconnecting…" : "Connecting…")
                                        : net.n.connected ? "Connected  ·  " + panel.signal(net.n) + "%"
                                        : (net.n.known ? "Saved  ·  " : "") + panel.signal(net.n) + "%"
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: net.n.stateChanging ? Theme.yellow : net.n.connected ? Theme.green : Theme.overlay0
                                }
                            }
                            MouseArea {
                                id: na
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: net.n.stateChanging ? Qt.BusyCursor : Qt.PointingHandCursor
                                onClicked: if (!net.n.stateChanging) panel.clickNetwork(net.n)
                            }
                        }

                        // password entry for a new secured network
                        Rectangle {
                            visible: panel.pskFor === net.n
                            width: parent.width
                            height: visible ? 30 : 0
                            color: Theme.mantle
                            border.color: Theme.mauve
                            border.width: 1
                            BarText {
                                x: 8
                                anchors.verticalCenter: parent.verticalCenter
                                text: panel.psk === "" ? "Type the password, Enter to connect"
                                    : "•".repeat(panel.psk.length) + (panel.psk.length < 8 ? "   (8+ characters)" : "")
                                color: panel.psk === "" ? Theme.overlay0 : Theme.text
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Tailscale ──
    Column {
        width: parent.width
        spacing: 6
        visible: panel.ts !== null

        Divider {}
        Item {
            width: parent.width
            height: 18
            SectionLabel { text: "Tailscale" + (panel.ts && panel.ts.tailnet ? "  ·  " + panel.ts.tailnet : "") }
            BarText {
                anchors.right: parent.right
                text: !panel.ts ? "" : panel.ts.state === "Running" ? "Connected" : panel.ts.state
                color: panel.ts && panel.ts.state === "Running" ? Theme.green : Theme.peach
                font.pixelSize: 12
            }
        }
        InfoRow {
            label: panel.ts ? "This device  ·  " + panel.ts.self.name : ""
            value: panel.ts && panel.ts.state === "Running" ? panel.ts.self.ips[0] : ""
        }
        InfoRow { label: "Exit node"; value: panel.ts ? panel.ts.exitNode : "" }

        Repeater {
            model: panel.ts && panel.ts.state === "Running" ? panel.ts.peers : []
            Rectangle {
                id: peer
                required property var modelData
                readonly property var p: modelData
                width: parent.width
                height: 34
                color: pa.containsMouse ? Theme.surface0 : "transparent"

                BarText {
                    id: os
                    x: 8
                    width: 22
                    anchors.verticalCenter: parent.verticalCenter
                    text: panel.osIcon(peer.p.os)
                    font.pixelSize: 15
                    color: peer.p.online ? Theme.mauve : Theme.overlay0
                }
                Column {
                    anchors.left: os.right
                    anchors.leftMargin: 8
                    anchors.right: ipText.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    BarText {
                        width: parent.width
                        elide: Text.ElideRight
                        text: peer.p.name
                        font.pixelSize: 12
                        color: peer.p.online ? Theme.text : Theme.subtext0
                    }
                    BarText {
                        text: !peer.p.online ? "Offline" + (panel.ago(peer.p.lastSeen) ? "  ·  " + panel.ago(peer.p.lastSeen) : "")
                            : !peer.p.active ? "Online  ·  idle"
                            : peer.p.direct ? "Online  ·  direct" : "Online  ·  relay " + peer.p.relay
                        width: parent.width
                        elide: Text.ElideRight
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: peer.p.online ? Theme.green : Theme.overlay0
                    }
                }
                BarText {
                    id: ipText
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: panel.copied === peer.p.ip ? "Copied" : peer.p.ip
                    color: panel.copied === peer.p.ip ? Theme.green : pa.containsMouse ? Theme.mauve : Theme.subtext0
                    font.pixelSize: 12
                }
                MouseArea {
                    id: pa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: panel.copy(peer.p.ip)
                }
            }
        }
    }
}

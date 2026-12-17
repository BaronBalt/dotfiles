import QtQuick
import Quickshell

// Dropdown under the Mullvad shield: tunnel state, connect/disconnect, the
// relay location (countries, expandable to cities) and the main settings.
// State lives in the Mullvad singleton.
Dropdown {
    id: panel
    name: "vpn"
    alignRight: true
    panelWidth: 360

    readonly property var info: Mullvad.info
    readonly property var loc: Mullvad.location
    readonly property var relay: info ? info.relay : null
    readonly property var countries: info ? info.countries : []
    property string expanded: ""            // country code whose cities are shown

    onOpenChanged: if (open) { Mullvad.refresh(); expanded = ""; scrollToChoice(); }
    onCountriesChanged: if (open) scrollToChoice()
    // put the chosen country near the top of the list (rows are 28 px, all folded)
    function scrollToChoice() {
        const i = relay ? countries.findIndex(c => c.code === relay.country) : -1;
        if (i < 0) return;
        locList.contentY = Math.max(0, Math.min(i * 28 - 28, locList.contentHeight - locList.height));
    }

    function countryName(code) { const c = countries.find(x => x.code === code); return c ? c.name : code.toUpperCase(); }
    function cityName(cc, code) {
        const c = countries.find(x => x.code === cc);
        const t = c ? c.cities.find(x => x.code === code) : null;
        return t ? t.name : code;
    }
    readonly property string relayText: !relay || relay.kind === "any" ? "Anywhere"
        : relay.kind === "country" ? countryName(relay.country)
        : relay.kind === "city" ? cityName(relay.country, relay.city) + ", " + countryName(relay.country)
        : relay.host || relay.kind
    function days(iso) { return Math.round((Date.parse(iso.replace(" ", "T").replace(" ", "")) - Date.now()) / 86400000); }

    component Divider: Rectangle { width: parent.width; height: 1; color: Theme.surface0 }
    component SectionLabel: BarText { color: Theme.subtext0; font.pixelSize: 12 }
    component InfoRow: Item {
        id: ir
        property string label
        property string value
        width: parent.width
        height: 20
        visible: value !== ""
        BarText { text: ir.label; color: Theme.overlay0; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
        BarText {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: ir.value
            font.pixelSize: 12
        }
    }
    component SettingRow: Item {
        id: sr
        property string label
        property string sub
        property bool checked
        property bool enabled: true
        signal toggled()
        width: parent.width
        height: 34
        opacity: enabled ? 1 : 0.5
        Column {
            anchors.verticalCenter: parent.verticalCenter
            BarText { text: sr.label; font.pixelSize: 12 }
            BarText { text: sr.sub; color: Theme.overlay0; font.pixelSize: 11 }
        }
        Toggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: sr.checked
            onToggled: if (sr.enabled) sr.toggled()
        }
    }

    // ── header ──
    Item {
        width: parent.width
        height: title.implicitHeight
        BarText { id: title; text: "\u{f099d}  Mullvad VPN"; color: Theme.mauve; font.weight: Font.Bold }
        BarText {
            anchors.right: parent.right
            font.pixelSize: 12
            text: Mullvad.state === "connected" ? "Connected"
                : Mullvad.state === "connecting" ? "Connecting…"
                : Mullvad.state === "disconnecting" ? "Disconnecting…"
                : Mullvad.state === "error" ? (Mullvad.blocking ? "Blocking" : "Error")
                : Mullvad.lockedDown ? "Off, blocking" : "Off"
            color: Mullvad.up ? Theme.green : Mullvad.busy ? Theme.yellow
                : Mullvad.state === "error" || Mullvad.lockedDown ? Theme.red : Theme.overlay0
        }
    }

    Divider {}

    // ── where the traffic comes out ──
    Column {
        width: parent.width
        spacing: 2
        BarText {
            width: parent.width
            elide: Text.ElideRight
            text: panel.loc ? [panel.loc.city, panel.loc.country].filter(x => x).join(", ") : Mullvad.busy ? "…" : "Unknown"
            font.pixelSize: 13
            font.weight: Font.Bold
        }
        InfoRow { label: "Server"; value: Mullvad.up && panel.loc && panel.loc.hostname ? panel.loc.hostname : "" }
        InfoRow {
            label: Mullvad.up ? "VPN IP" : "Your IP"
            value: panel.loc && panel.loc.ipv4 ? panel.loc.ipv4 : ""
        }
        BarText {
            visible: Mullvad.state === "error"
            width: parent.width
            wrapMode: Text.Wrap
            text: Mullvad.errorText + (Mullvad.blocking ? ". Mullvad blocks the internet until you disconnect." : "")
            color: Theme.red
            font.pixelSize: 11
        }
        BarText {
            visible: !Mullvad.loggedIn && Mullvad.state !== "error"
            width: parent.width
            wrapMode: Text.Wrap
            text: (panel.info && panel.info.revoked ? "This device was logged out of your Mullvad account. " : "Not logged in. ")
                + "Log in in the Mullvad app to connect."
            color: Theme.peach
            font.pixelSize: 11
        }
        BarText {
            visible: Mullvad.expired && Mullvad.state !== "error"
            width: parent.width
            wrapMode: Text.Wrap
            text: "Your Mullvad account ran out on " + (panel.info ? panel.info.expiry.split(" ")[0] : "")
                + ". Add time on mullvad.net to connect again."
            color: Theme.peach
            font.pixelSize: 11
        }
    }

    // ── main button ──
    Rectangle {
        width: parent.width
        height: 30
        // connect when off and logged in; otherwise disconnect / cancel; logged out: open the app
        readonly property string action: Mullvad.up || Mullvad.busy || Mullvad.state === "error" ? "disconnect"
            : Mullvad.expired ? "pay" : Mullvad.loggedIn ? "connect" : "app"
        color: action === "connect" ? (ba.containsMouse ? Theme.lavender : Theme.mauve)
            : ba.containsMouse ? (action === "disconnect" ? Theme.red : Theme.mauve) : Theme.surface0
        BarText {
            anchors.centerIn: parent
            text: parent.action === "connect" ? "Connect"
                : parent.action === "app" ? "Open the Mullvad app"
                : parent.action === "pay" ? "Add time to connect  \u{f03cc}"
                : Mullvad.state === "connecting" ? "Cancel" : "Disconnect"
            font.pixelSize: 12
            font.weight: Font.Bold
            color: parent.action === "connect" || ba.containsMouse ? Theme.mantle : Theme.text
        }
        MouseArea {
            id: ba
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (parent.action === "connect") Mullvad.connect();
                else if (parent.action === "disconnect") Mullvad.disconnect();
                else if (parent.action === "pay") { Mullvad.openAccountSite(); panel.bar.openPanel = ""; }
                else { Mullvad.openApp(); panel.bar.openPanel = ""; }
            }
        }
    }

    Divider {}

    // ── location ──
    Item {
        width: parent.width
        height: 18
        SectionLabel { text: "Location" }
        BarText {
            anchors.right: parent.right
            text: panel.relayText
            color: Theme.mauve
            font.pixelSize: 12
        }
    }
    Flickable {
        id: locList
        width: parent.width
        height: 200
        contentHeight: list.implicitHeight
        clip: true
        Column {
            id: list
            width: parent.width
            Repeater {
                model: panel.countries
                Column {
                    id: country
                    required property var modelData
                    readonly property var c: modelData
                    readonly property bool chosen: panel.relay && panel.relay.country === c.code
                    readonly property bool open: panel.expanded === c.code
                    width: list.width

                    Rectangle {
                        width: parent.width
                        height: 28
                        color: ca.containsMouse ? Theme.surface0 : "transparent"
                        BarText {
                            x: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: country.c.name
                            font.pixelSize: 12
                            font.weight: country.chosen ? Font.Bold : Font.Normal
                            color: country.chosen ? Theme.mauve : Theme.text
                        }
                        MouseArea {
                            id: ca
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Mullvad.setLocation(country.c.code, "")
                        }
                        // cities: only worth expanding with more than one
                        BarText {
                            visible: country.c.cities.length > 1
                            anchors.right: parent.right
                            anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            width: 40
                            horizontalAlignment: Text.AlignRight
                            text: country.c.cities.length + (country.open ? "  \u{f0143}" : "  \u{f0140}")
                            font.pixelSize: 11
                            color: xa.containsMouse ? Theme.mauve : Theme.overlay0
                            MouseArea {
                                id: xa
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: panel.expanded = country.open ? "" : country.c.code
                            }
                        }
                    }
                    Repeater {
                        model: country.open ? country.c.cities : []
                        Rectangle {
                            id: city
                            required property var modelData
                            readonly property bool chosen: country.chosen && panel.relay.city === modelData.code
                            width: country.width
                            height: 24
                            color: ta.containsMouse ? Theme.surface0 : "transparent"
                            BarText {
                                x: 24
                                anchors.verticalCenter: parent.verticalCenter
                                text: city.modelData.name
                                font.pixelSize: 12
                                font.weight: city.chosen ? Font.Bold : Font.Normal
                                color: city.chosen ? Theme.mauve : Theme.subtext0
                            }
                            MouseArea {
                                id: ta
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Mullvad.setLocation(country.c.code, city.modelData.code)
                            }
                        }
                    }
                }
            }
        }
    }

    Divider {}

    // ── settings ──
    SettingRow {
        label: "Lockdown mode"
        sub: "Block the internet whenever the VPN is off"
        checked: panel.info ? panel.info.lockdown : false
        // turning it on while logged out or expired would cut the internet off
        enabled: Mullvad.canConnect || checked
        onToggled: Mullvad.setLockdown(!checked)
    }
    SettingRow {
        label: "Auto-connect"
        sub: "Connect when the computer starts"
        checked: panel.info ? panel.info.autoConnect : false
        onToggled: Mullvad.setAutoConnect(!checked)
    }
    SettingRow {
        label: "Local network sharing"
        sub: "Reach printers and devices on your LAN"
        checked: panel.info ? panel.info.lan : false
        onToggled: Mullvad.setLan(!checked)
    }

    // account: paid-until line, and a link to add time on mullvad.net
    Item {
        width: parent.width
        height: 22
        BarText {
            anchors.left: parent.left
            anchors.right: addTime.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            readonly property bool known: Mullvad.loggedIn && panel.info !== null && panel.info.expiry !== ""
            readonly property int d: known ? panel.days(panel.info.expiry) : 0
            readonly property string date: known ? panel.info.expiry.split(" ")[0] : ""
            text: !known ? "Account" : d < 0 ? "Expired on " + date
                : "Paid until " + date + "  ·  " + d + (d === 1 ? " day" : " days") + " left"
            color: !known ? Theme.overlay0 : d < 0 ? Theme.red : d < 7 ? Theme.peach : Theme.overlay0
            font.pixelSize: 11
        }
        Rectangle {
            id: addTime
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: addLabel.implicitWidth + 20
            height: 22
            color: aa.containsMouse ? Theme.mauve : Theme.surface0
            BarText {
                id: addLabel
                anchors.centerIn: parent
                text: "Add time  \u{f03cc}"
                font.pixelSize: 12
                color: aa.containsMouse ? Theme.mantle : Theme.text
            }
            MouseArea {
                id: aa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { Mullvad.openAccountSite(); panel.bar.openPanel = ""; }
            }
        }
    }
}

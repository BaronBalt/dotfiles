import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire

// Dropdown under the volume icon: output + mic with live levels, device
// switching, and per-app volume. Links to pavucontrol for everything else.
Dropdown {
    id: panel
    name: "sound"
    alignRight: true
    panelWidth: 360

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var all: Pipewire.nodes.values.filter(n => n.audio)
    readonly property var sinks: all.filter(n => n.isSink && !n.isStream)
    readonly property var sources: all.filter(n => !n.isSink && !n.isStream)

    // Playback streams grouped by app, so 3 Zen tabs become one "Zen" slider.
    // (isSink is set on playback streams too, so go by media.class.)
    readonly property var apps: {
        const groups = {};
        for (const n of all) {
            const p = n.properties || {};
            if (!n.isStream || p["media.class"] !== "Stream/Output/Audio") continue;
            const bin = p["application.process.binary"] || "";
            let key = p["application.name"] || n.description || n.name;
            if (/webrtc/i.test(key) && bin) key = bin;   // Discord/Vesktop calls itself "WEBRTC VoiceEngine"
            if (!groups[key]) groups[key] = { name: key, icons: [p["application.icon-name"], bin, bin.replace(/-bin$/, ""), key.toLowerCase()].filter(x => x), nodes: [] };
            groups[key].nodes.push(n);
        }
        return Object.values(groups).sort((a, b) => a.name.localeCompare(b.name));
    }

    function findIcon(names) {
        for (const n of names) {
            const p = Quickshell.iconPath(n, true);
            if (p !== "") return p;
        }
        return "";
    }

    PwObjectTracker { objects: panel.all }

    onOpenChanged: if (open) HeadsetBattery.refresh()

    function label(n) { return n ? (n.description || n.nickname || n.name) : "None"; }

    component Header: Item {
        id: h
        property string icon
        property string title
        property string detail
        property color accent: Theme.mauve
        width: parent.width
        height: t.implicitHeight
        BarText { id: t; text: h.icon + "  " + h.title; color: h.accent; font.weight: Font.Bold }
        BarText {
            anchors.left: t.right; anchors.leftMargin: 10
            anchors.right: parent.right
            text: h.detail
            color: Theme.subtext0
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
        }
    }
    component Divider: Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

    // ── output ──
    Header { icon: "\u{f057e}"; title: "Output"; detail: panel.label(panel.sink) }
    BarText {
        visible: HeadsetBattery.available
        text: HeadsetBattery.glyph() + "  " + (HeadsetBattery.device || "Headset") + "  ·  " + HeadsetBattery.level + "%"
            + (HeadsetBattery.charging ? "  charging" : "")
        color: HeadsetBattery.low ? Theme.red : HeadsetBattery.charging ? Theme.green : Theme.subtext0
        font.pixelSize: 12
    }
    NodeControl {
        width: parent.width
        nodes: panel.sink ? [panel.sink] : []
        meter: true
        live: panel.open
    }
    DeviceList {
        devices: panel.sinks
        current: panel.sink
        onPicked: n => Pipewire.preferredDefaultAudioSink = n
    }

    Divider {}

    // ── input ──
    Header { icon: "\u{f036c}"; title: "Input"; detail: panel.label(panel.source); accent: Theme.blue }
    NodeControl {
        width: parent.width
        nodes: panel.source ? [panel.source] : []
        accent: Theme.blue
        icon: "\u{f036c}"
        mutedIcon: "\u{f036d}"
        meter: true
        live: panel.open
    }
    DeviceList {
        devices: panel.sources
        current: panel.source
        onPicked: n => Pipewire.preferredDefaultAudioSource = n
    }

    Divider {}

    // ── apps ──
    Header { icon: "\u{f0388}"; title: "Apps"; accent: Theme.green }
    BarText {
        visible: panel.apps.length === 0
        text: "Nothing playing"
        color: Theme.overlay0
        font.pixelSize: 12
    }
    Repeater {
        model: panel.apps

        Column {
            id: app
            required property var modelData
            width: parent.width
            spacing: 4

            Row {
                spacing: 8
                IconImage {
                    readonly property string path: panel.findIcon(app.modelData.icons)
                    visible: path !== ""
                    source: path
                    implicitSize: 14
                    anchors.verticalCenter: parent.verticalCenter
                }
                BarText {
                    text: app.modelData.name
                    color: Theme.subtext0
                    font.pixelSize: 12
                }
            }
            NodeControl {
                width: parent.width
                nodes: app.modelData.nodes
                accent: Theme.green
            }
        }
    }

    Divider {}

    // ── footer ──
    Item {
        width: parent.width
        height: more.implicitHeight
        IconButton {
            id: more
            anchors.right: parent.right
            text: "\u{f0493}  pavucontrol"
            font.pixelSize: 12
            normalColor: Theme.subtext0
            onClicked: {
                panel.close();
                Quickshell.execDetached(["pavucontrol"]);
            }
        }
    }
}

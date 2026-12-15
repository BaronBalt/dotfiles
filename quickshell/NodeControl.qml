import QtQuick
import Quickshell.Services.Pipewire

// Mute button + slider + percentage for one or more pipewire nodes (several
// streams of one app are moved together), with an optional live level meter.
Column {
    id: root
    property var nodes: []
    property color accent: Theme.mauve
    property string icon: "\u{f057e}"
    property string mutedIcon: "\u{f0581}"
    property bool meter: false
    property bool live: true

    readonly property var first: nodes.length > 0 && nodes[0] && nodes[0].audio ? nodes[0] : null
    readonly property real volume: first ? first.audio.volume : 0
    readonly property bool muted: first ? first.audio.muted : false

    spacing: 6

    PwObjectTracker { objects: root.nodes }

    Row {
        width: parent.width
        spacing: 10

        IconButton {
            width: 20
            anchors.verticalCenter: parent.verticalCenter
            text: root.muted ? root.mutedIcon : root.icon
            normalColor: root.muted ? Theme.overlay0 : Theme.text
            onClicked: {
                const m = !root.muted;
                for (const n of root.nodes) if (n && n.audio) n.audio.muted = m;
            }
        }

        VolumeSlider {
            width: parent.width - 20 - 44 - 20
            anchors.verticalCenter: parent.verticalCenter
            value: root.volume
            accent: root.accent
            dimmed: root.muted
            onMoved: v => {
                for (const n of root.nodes) if (n && n.audio) n.audio.volume = v;
            }
        }

        BarText {
            width: 44
            horizontalAlignment: Text.AlignRight
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(root.volume * 100) + "%"
            color: root.muted ? Theme.overlay0 : Theme.text
            font.pixelSize: 12
        }
    }

    // live level, inset to line up with the slider
    Rectangle {
        visible: root.meter
        x: 30
        width: parent.width - 30 - 54
        height: 2
        color: Theme.surface0

        PwNodePeakMonitor {
            id: peaks
            node: root.first
            enabled: root.meter && root.live && !root.muted
        }

        Rectangle {
            height: parent.height
            width: parent.width * Math.min(1, peaks.peak)
            color: peaks.peak > 0.9 ? Theme.red : Theme.subtext0
            Behavior on width { NumberAnimation { duration: 60 } }
        }
    }
}

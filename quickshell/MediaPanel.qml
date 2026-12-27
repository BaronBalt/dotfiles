import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "titles.js" as Titles

// Dropdown under the now-playing module: cover art, track info, seekable
// progress, transport controls, shuffle/repeat, player volume. Shows the
// same player as the bar module; chips at the bottom switch to any other.
Dropdown {
    id: panel
    name: "media"
    alignRight: true
    panelWidth: 380

    readonly property var players: Mpris.players.values
    // the bar module's pick (Media.qml), unless a chip below was clicked
    property var preferred: null
    property var chosen: null
    readonly property var player: players.includes(chosen) ? chosen : preferred ?? players[0] ?? null
    onOpenChanged: if (!open) chosen = null

    function fmt(sec) {
        if (!isFinite(sec) || sec < 0) sec = 0;
        const s = Math.floor(sec % 60), m = Math.floor(sec / 60) % 60, h = Math.floor(sec / 3600);
        return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s).padStart(2, "0");
    }

    // MPRIS doesn't push position updates; poll it while visible and playing.
    Timer {
        interval: 500
        repeat: true
        running: panel.open && panel.player !== null && panel.player.isPlaying
        onTriggered: panel.player.positionChanged()
    }
    Connections {
        target: panel
        function onOpenChanged() { if (panel.open && panel.player) panel.player.positionChanged(); }
    }

    BarText {
        visible: panel.player === null
        text: "Nothing playing"
        color: Theme.overlay0
    }

    // ── art + track info ──
    Row {
        visible: panel.player !== null
        width: parent.width
        spacing: 14

        Rectangle {
            id: artBox
            width: 96; height: 96
            color: Theme.surface0
            clip: true

            BarText {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: "\u{f075a}"
                font.pixelSize: 36
                color: Theme.overlay0
            }
            Image {
                id: art
                anchors.fill: parent
                source: panel.player ? panel.player.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize: Qt.size(192, 192)
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
        }

        Column {
            width: parent.width - artBox.width - parent.spacing
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            BarText {
                width: parent.width
                text: panel.player ? (Titles.clean(panel.player.trackTitle) || "Unknown title") : ""
                font.pixelSize: 15
                font.weight: Font.Bold
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            BarText {
                width: parent.width
                visible: text !== ""
                text: panel.player ? Titles.artist(panel.player.trackArtist) : ""
                color: Theme.mauve
                elide: Text.ElideRight
            }
            BarText {
                width: parent.width
                visible: text !== ""
                text: panel.player ? panel.player.trackAlbum : ""
                color: Theme.subtext0
                font.pixelSize: 12
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
            BarText {
                text: panel.player ? panel.player.identity : ""
                color: Theme.overlay0
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }
    }

    // ── progress ──
    Column {
        visible: panel.player !== null && panel.player.lengthSupported && panel.player.length > 0
        width: parent.width
        spacing: 2

        VolumeSlider {
            width: parent.width
            value: panel.player && panel.player.length > 0 ? panel.player.position / panel.player.length : 0
            enabled: panel.player !== null && panel.player.canSeek
            onMoved: v => { if (panel.player.canSeek) panel.player.position = v * panel.player.length; }
        }
        Item {
            width: parent.width
            height: pos.implicitHeight
            BarText {
                id: pos
                text: panel.player ? panel.fmt(panel.player.position) : ""
                color: Theme.subtext0; font.pixelSize: 11
            }
            BarText {
                anchors.right: parent.right
                text: panel.player ? panel.fmt(panel.player.length) : ""
                color: Theme.subtext0; font.pixelSize: 11
            }
        }
    }

    // ── controls ──
    Row {
        visible: panel.player !== null
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 26

        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: panel.player !== null && panel.player.shuffleSupported
            text: "\u{f049d}"
            normalColor: panel.player && panel.player.shuffle ? Theme.mauve : Theme.overlay0
            onClicked: panel.player.shuffle = !panel.player.shuffle
        }
        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            text: "\u{f04ae}"
            font.pixelSize: 20
            normalColor: panel.player && panel.player.canGoPrevious ? Theme.text : Theme.surface1
            onClicked: if (panel.player.canGoPrevious) panel.player.previous()
        }
        Rectangle {
            width: 40; height: 40
            color: playArea.containsMouse ? Theme.text : Theme.mauve
            BarText {
                anchors.centerIn: parent
                text: panel.player && panel.player.isPlaying ? "\u{f03e4}" : "\u{f040a}"
                font.pixelSize: 22
                color: Theme.mantle
            }
            MouseArea {
                id: playArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (panel.player.canTogglePlaying) panel.player.togglePlaying()
            }
        }
        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            text: "\u{f04ad}"
            font.pixelSize: 20
            normalColor: panel.player && panel.player.canGoNext ? Theme.text : Theme.surface1
            onClicked: if (panel.player.canGoNext) panel.player.next()
        }
        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: panel.player !== null && panel.player.loopSupported
            text: panel.player && panel.player.loopState === MprisLoopState.Track ? "\u{f0458}" : "\u{f0456}"
            normalColor: panel.player && panel.player.loopState !== MprisLoopState.None ? Theme.mauve : Theme.overlay0
            // off → playlist → track → off
            onClicked: panel.player.loopState = panel.player.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                : panel.player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
        }
    }

    // ── player volume ──
    Row {
        visible: panel.player !== null && panel.player.volumeSupported
        width: parent.width
        spacing: 10

        BarText {
            width: 20
            anchors.verticalCenter: parent.verticalCenter
            text: "\u{f057e}"
            font.pixelSize: 15
            color: Theme.subtext0
        }
        VolumeSlider {
            width: parent.width - 20 - 44 - 20
            anchors.verticalCenter: parent.verticalCenter
            value: panel.player ? panel.player.volume : 0
            onMoved: v => panel.player.volume = v
        }
        BarText {
            width: 44
            horizontalAlignment: Text.AlignRight
            anchors.verticalCenter: parent.verticalCenter
            text: panel.player ? Math.round(panel.player.volume * 100) + "%" : ""
            font.pixelSize: 12
        }
    }

    // ── player switcher ──
    Rectangle {
        visible: panel.players.length > 1
        width: parent.width; height: 1; color: Theme.surface0
    }
    Flow {
        visible: panel.players.length > 1
        width: parent.width
        spacing: 6

        Repeater {
            model: panel.players

            Rectangle {
                id: chip
                required property var modelData
                readonly property bool current: modelData === panel.player
                width: chipText.implicitWidth + 16
                height: 22
                color: current ? Theme.mauve : chipArea.containsMouse ? Theme.surface1 : Theme.surface0

                BarText {
                    id: chipText
                    anchors.centerIn: parent
                    text: (chip.modelData.isPlaying ? "\u{f040a} " : "") + chip.modelData.identity
                    font.pixelSize: 11
                    color: chip.current ? Theme.mantle : Theme.text
                }
                MouseArea {
                    id: chipArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: panel.chosen = chip.modelData
                }
            }
        }
    }

    // ── footer ──
    Item {
        visible: panel.player !== null && panel.player.canRaise
        width: parent.width
        height: raiseBtn.implicitHeight
        IconButton {
            id: raiseBtn
            anchors.right: parent.right
            text: "\u{f03cc}  Open " + (panel.player ? panel.player.identity : "")
            font.pixelSize: 12
            normalColor: Theme.subtext0
            onClicked: {
                panel.close();
                panel.player.raise();
            }
        }
    }
}

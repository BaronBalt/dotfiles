import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// The OSD box (Osd.qml): centered under the bar on the focused monitor,
// styled like the dropdowns. Clicks pass through it.
PanelWindow {
    id: win
    required property var bar
    screen: bar.screen

    readonly property bool focused: Hyprland.focusedMonitor !== null && Hyprland.focusedMonitor.name === bar.screen.name
    // the sound dropdown already shows what's changing
    readonly property bool want: Osd.shown && focused && bar.openPanel !== "sound"
    visible: want || fade.running

    anchors.top: true
    margins.top: 6
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    color: "transparent"
    implicitWidth: 320
    implicitHeight: box.height
    mask: Region {}

    Timer { id: fade; interval: 200 }
    onWantChanged: if (!want) fade.restart()

    Rectangle {
        id: box
        width: parent.width
        height: 58
        color: Theme.panelBg
        border.color: Theme.surface1
        border.width: 1
        opacity: win.want ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }

        BarText {
            id: icon
            x: 14
            width: 26
            anchors.verticalCenter: parent.verticalCenter
            text: Osd.icon
            font.pixelSize: 20
            color: Osd.muted ? Theme.overlay0 : Theme.mauve
        }

        Column {
            anchors.left: icon.right
            anchors.leftMargin: 10
            anchors.right: pct.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7

            Item {
                width: parent.width
                height: lbl.implicitHeight
                BarText {
                    id: lbl
                    width: parent.width - extra.implicitWidth - 8
                    text: Osd.label
                    elide: Text.ElideRight
                    color: Theme.subtext0
                    font.pixelSize: 12
                }
                BarText {
                    id: extra
                    anchors.right: parent.right
                    text: Osd.extra
                    color: Theme.subtext0
                    font.pixelSize: 12
                }
            }
            Rectangle {
                width: parent.width
                height: 6
                color: Theme.surface0
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, Osd.value))
                    height: parent.height
                    color: Osd.muted ? Theme.overlay0 : Theme.mauve
                    Behavior on width { NumberAnimation { duration: 90 } }
                }
            }
        }

        BarText {
            id: pct
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 36
            horizontalAlignment: Text.AlignRight
            text: Math.round(Osd.value * 100)
            color: Osd.muted ? Theme.overlay0 : Theme.text
            font.pixelSize: 13
            font.weight: Font.Bold
        }
    }
}

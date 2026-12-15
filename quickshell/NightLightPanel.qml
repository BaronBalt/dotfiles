import QtQuick

// Dropdown under the moon/sun: on/off, colour temperature, brightness and presets.
Dropdown {
    id: panel
    name: "nightlight"
    alignRight: true
    panelWidth: 320

    readonly property var presets: [
        { name: "Candle", k: 1900 },
        { name: "Warm", k: 2700 },
        { name: "Evening", k: 3400 },
        { name: "Soft", k: 4500 }
    ]

    // ── header ──
    Item {
        width: parent.width
        height: title.implicitHeight
        BarText {
            id: title
            text: "\uf186  Night light"
            color: Theme.peach
            font.weight: Font.Bold
        }
        BarText {
            anchors.left: title.right; anchors.leftMargin: 10
            text: NightLight.running ? "On" : "Off"
            color: Theme.subtext0
        }
        Toggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: NightLight.running
            accent: Theme.peach
            onToggled: NightLight.toggle()
        }
    }

    Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

    // ── temperature ──
    Column {
        width: parent.width
        spacing: 6

        Item {
            width: parent.width
            height: tl.implicitHeight
            BarText { id: tl; text: "  Temperature"; color: Theme.subtext0; font.pixelSize: 12 }
            BarText { anchors.right: parent.right; text: NightLight.temperature + " K"; font.pixelSize: 12 }
        }

        // warm → neutral gradient behind the slider so the position reads as a colour
        Item {
            width: parent.width
            height: 16
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 6
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#ff8a3d" }
                    GradientStop { position: 0.5; color: "#ffd2a1" }
                    GradientStop { position: 1.0; color: "#f2f0ff" }
                }
                opacity: NightLight.running ? 0.9 : 0.35
            }
            VolumeSlider {
                id: tempSlider
                anchors.fill: parent
                readonly property real span: NightLight.maxTemp - NightLight.minTemp
                value: (NightLight.temperature - NightLight.minTemp) / span
                trackColor: "transparent"
                showFill: false
                handleColor: NightLight.running ? Theme.text : Theme.overlay0
                onMoved: v => NightLight.setTemperature(NightLight.minTemp + v * span)
            }
        }

        Row {
            spacing: 6
            Repeater {
                model: panel.presets
                Rectangle {
                    id: chip
                    required property var modelData
                    readonly property bool current: NightLight.temperature === modelData.k
                    width: (panel.panelWidth - 28 - 18) / 4
                    height: 24
                    color: current ? Theme.peach : chipArea.containsMouse ? Theme.surface1 : Theme.surface0
                    BarText {
                        anchors.centerIn: parent
                        text: chip.modelData.name
                        font.pixelSize: 11
                        color: chip.current ? Theme.mantle : Theme.text
                    }
                    MouseArea {
                        id: chipArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: NightLight.setTemperature(chip.modelData.k)
                    }
                }
            }
        }
    }

    // ── brightness (gamma) ──
    Column {
        width: parent.width
        spacing: 6

        Item {
            width: parent.width
            height: gl.implicitHeight
            BarText { id: gl; text: "\u{f00df}  Brightness"; color: Theme.subtext0; font.pixelSize: 12 }
            BarText { anchors.right: parent.right; text: NightLight.gamma + "%"; font.pixelSize: 12 }
        }
        VolumeSlider {
            width: parent.width
            value: (NightLight.gamma - 20) / 80
            accent: Theme.peach
            dimmed: !NightLight.running
            onMoved: v => NightLight.setGamma(20 + v * 80)
        }
    }

    Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

    // ── schedule ──
    Item {
        width: parent.width
        height: sl.implicitHeight
        BarText { id: sl; text: "\u{f0954}  Schedule"; color: Theme.subtext0; font.pixelSize: 12 }
        Toggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: NightLight.scheduled
            accent: Theme.peach
            onToggled: NightLight.setScheduled(!NightLight.scheduled)
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 18
        opacity: NightLight.scheduled ? 1 : 0.4

        Column {
            spacing: 2
            BarText { anchors.horizontalCenter: parent.horizontalCenter; text: "On at"; color: Theme.subtext0; font.pixelSize: 11 }
            TimeSpin {
                minutes: NightLight.onAt
                accent: NightLight.scheduled ? Theme.text : Theme.subtext0
                onChanged: m => NightLight.setOnAt(m)
            }
        }
        BarText {
            anchors.verticalCenter: parent.verticalCenter
            text: "\uf061"
            color: Theme.overlay0
        }
        Column {
            spacing: 2
            BarText { anchors.horizontalCenter: parent.horizontalCenter; text: "Off at"; color: Theme.subtext0; font.pixelSize: 11 }
            TimeSpin {
                minutes: NightLight.offAt
                accent: NightLight.scheduled ? Theme.text : Theme.subtext0
                onChanged: m => NightLight.setOffAt(m)
            }
        }
    }

    BarText {
        visible: NightLight.scheduled
        anchors.horizontalCenter: parent.horizontalCenter
        text: NightLight.inWindow
            ? "Scheduled on until " + NightLight.fmt(NightLight.offAt)
            : "Turns on at " + NightLight.fmt(NightLight.onAt)
        color: Theme.peach
        font.pixelSize: 11
        font.weight: Font.Medium
    }

    BarText {
        visible: !NightLight.running
        width: parent.width
        text: "Changes apply the next time it's switched on."
        color: Theme.overlay0
        font.pixelSize: 11
        font.weight: Font.Medium
        wrapMode: Text.Wrap
    }
}

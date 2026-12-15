import QtQuick
import Quickshell

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: Theme.base

    // name of the dropdown currently open on this bar ("" = none); see Dropdown.qml
    property string openPanel: ""

    // Left
    Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Workspaces { screen: bar.screen }
        CpuCat {
            id: cat
            onClicked: sysPanel.toggle()
        }
    }

    PowerPanel {
        id: powerPanel
        target: power
        bar: bar
    }

    NightLightPanel {
        id: nightPanel
        target: sunset
        bar: bar
    }

    MediaPanel {
        id: mediaPanel
        target: media
        bar: bar
        preferred: media.player
    }

    BluetoothPanel {
        id: btPanel
        target: bt
        bar: bar
    }

    SoundPanel {
        id: soundPanel
        target: volume
        bar: bar
    }

    SysPanel {
        id: sysPanel
        target: cat
        bar: bar
    }

    // Center
    Clock {
        id: clockModule
        anchors.centerIn: parent
        onClicked: calendarPanel.toggle()
    }

    CalendarPanel {
        id: calendarPanel
        target: clockModule
        bar: bar
    }

    // Right
    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Media {
            id: media
            onClicked: m => { if (m.button === Qt.LeftButton) mediaPanel.toggle(); }
        }
        Tray { bar: bar }
        Sunset {
            id: sunset
            onClicked: m => { if (m.button === Qt.LeftButton) nightPanel.toggle(); }
        }
        BluetoothModule {
            id: bt
            onClicked: m => {
                if (m.button === Qt.LeftButton) btPanel.toggle();
                else if (m.button === Qt.RightButton) Quickshell.execDetached(["blueman-manager"]);
            }
        }
        Volume {
            id: volume
            onClicked: m => {
                if (m.button === Qt.LeftButton) soundPanel.toggle();
                else if (m.button === Qt.RightButton) Quickshell.execDetached(["pavucontrol"]);
            }
        }
        Notifications {}
        Module {
            id: power
            text: "⏻"
            // left: power dropdown; right: the fuzzel power-menu (also on the keybind)
            onClicked: m => {
                if (m.button === Qt.RightButton) Quickshell.execDetached(["power-menu"]);
                else powerPanel.toggle();
            }
        }
        Item { width: 2; height: 1 } // waybar's trailing margin-right
    }
}

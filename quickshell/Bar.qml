import QtQuick
import Quickshell
import Quickshell.Wayland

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
    color: Theme.barBg

    // name of the dropdown currently open on this bar ("" = none); see Dropdown.qml
    property string openPanel: ""

    // A bar normally never takes the keyboard. While a dropdown is open it grabs
    // it, so the dropdown (a popup of this window) can be driven by keys; keys
    // arrive here and are passed to whichever dropdown is open.
    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.keyboardFocus: openPanel !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    readonly property var panels: [sysPanel, calendarPanel, mediaPanel, nightPanel, btPanel, soundPanel, powerPanel, netPanel, vpnPanel, trayPanel, notifPanel]

    Item {
        id: keyRouter
        focus: true
        Keys.onPressed: e => {
            const p = bar.panels.find(x => x.open);
            if (!p) return;
            if (e.key === Qt.Key_Escape) {
                p.close();
                e.accepted = true;
            } else {
                p.keyPressed(e);
            }
        }
    }
    onOpenPanelChanged: if (openPanel !== "") keyRouter.forceActiveFocus()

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

    NetworkPanel {
        id: netPanel
        target: net
        bar: bar
    }

    MullvadPanel {
        id: vpnPanel
        target: vpn
        bar: bar
    }

    TrayPanel {
        id: trayPanel
        target: tray
        bar: bar
    }

    NotificationPanel {
        id: notifPanel
        target: bell
        bar: bar
    }

    NotifPopups { bar: bar }
    OsdWindow { bar: bar }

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
        Tray {
            id: tray
            open: trayPanel.open
            onClicked: trayPanel.toggle()
        }
        Sunset {
            id: sunset
            onClicked: m => { if (m.button === Qt.LeftButton) nightPanel.toggle(); }
        }
        MullvadModule {
            id: vpn
            onClicked: m => {
                if (m.button === Qt.LeftButton) vpnPanel.toggle();
                else if (m.button === Qt.RightButton) Mullvad.openApp();
            }
        }
        NetworkModule {
            id: net
            onClicked: m => {
                if (m.button === Qt.LeftButton) netPanel.toggle();
                else if (m.button === Qt.RightButton) Quickshell.execDetached(["kitty", "-e", "nmtui"]);
            }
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
        Notifications {
            id: bell
            onClicked: m => {
                if (m.button === Qt.LeftButton) notifPanel.toggle();
                else if (m.button === Qt.RightButton) Notifs.toggleDnd();
                else Notifs.clearAll();
            }
        }
        Module {
            id: power
            text: "⏻"
            onClicked: powerPanel.toggle()
        }
        Item { width: 2; height: 1 } // waybar's trailing margin-right
    }
}

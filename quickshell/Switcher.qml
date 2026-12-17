import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

// Window switcher with live previews, most recently used first (Super+Tab).
//   qs ipc call switcher next|prev
// Hold Super and tap Tab to move, release Super to switch; a quick Super+Tab
// goes straight back to the previous window without showing anything.
// Super's release also comes from Hyprland (qs ipc call switcher release).
// Also: arrows / Shift+Tab to move, Enter or click to switch, Esc to cancel.
PanelWindow {
    id: win

    property bool open: false
    property bool shown: false              // visible content (after a beat, see below)
    property int sel: 0
    property var wins: []                   // hyprctl clients, by focus history
    property int pending: 0                 // steps asked for before the list arrived
    property bool releasedEarly: false      // Super let go before the list arrived

    readonly property int cols: Math.max(1, Math.min(wins.length, 4))
    readonly property int tileW: 280
    readonly property int tileH: 158

    function step(d) {
        if (!open) {
            const fm = Hyprland.focusedMonitor;
            const s = fm ? Quickshell.screens.find(x => x.name === fm.name) : null;
            if (s) screen = s;
            wins = [];
            sel = 0;
            pending = d;
            releasedEarly = false;
            shown = false;
            open = true;
            showDelay.restart();
            clients.running = true;
            keys.forceActiveFocus();
            return;
        }
        if (wins.length === 0) { pending += d; return; }
        sel = (sel + d + wins.length) % wins.length;
    }
    function activate(i) {
        const w = wins[i];
        close();
        if (w) Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.focus({ window = "address:${w.address}" })`]);
    }
    function close() {
        open = false;
        shown = false;
    }
    function superReleased() {
        if (!open) return;
        if (wins.length > 0) activate(sel);
        else releasedEarly = true;
    }

    IpcHandler {
        target: "switcher"
        function next(): void { win.step(1); }
        function prev(): void { win.step(-1); }
        // Hyprland runs this when Super is let go (a timer in hypr/cfg/keybinds.lua):
        // catches a quick tap, released before this window had the keyboard
        function release(): void { win.superReleased(); }
    }

    Process {
        id: clients
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = [];
                try { list = JSON.parse(this.text); } catch (e) {}
                list = list.filter(c => c.mapped && c.focusHistoryID >= 0)
                    .sort((a, b) => a.focusHistoryID - b.focusHistoryID);
                if (list.length === 0) { win.close(); return; }
                win.sel = ((win.pending % list.length) + list.length) % list.length;
                win.wins = list;
                if (win.releasedEarly) win.activate(win.sel);
            }
        }
    }

    // the Wayland window for a hyprctl client, for the live preview
    function toplevel(address) {
        const a = address.replace(/^0x/, "");
        const t = Hyprland.toplevels.values.find(t => t.address.replace(/^0x/, "") === a);
        return t ? t.wayland : null;
    }
    function icon(c) {
        const e = DesktopEntries.heuristicLookup(c.class) ?? DesktopEntries.heuristicLookup(c.initialClass);
        return e ? Quickshell.iconPath(e.icon, true) : "";
    }

    // a quick tap switches before anything is drawn
    Timer { id: showDelay; interval: 130; onTriggered: win.shown = win.open }

    visible: open
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-switcher"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    // click outside the card cancels
    MouseArea {
        anchors.fill: parent
        onClicked: win.close()
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: e => {
            const n = win.wins.length;
            if (e.key === Qt.Key_Escape) win.close();
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) win.activate(win.sel);
            else if (n === 0) return;
            else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Right) win.sel = (win.sel + 1) % n;
            else if (e.key === Qt.Key_Backtab || e.key === Qt.Key_Left) win.sel = (win.sel - 1 + n) % n;
            else if (e.key === Qt.Key_Down) win.sel = Math.min(n - 1, win.sel + win.cols);
            else if (e.key === Qt.Key_Up) win.sel = Math.max(0, win.sel - win.cols);
            else return;
            e.accepted = true;
        }
        // letting go of Super switches, like Alt+Tab
        Keys.onReleased: e => {
            if (e.key === Qt.Key_Super_L || e.key === Qt.Key_Super_R || e.key === Qt.Key_Meta) {
                win.superReleased();
                e.accepted = true;
            }
        }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        opacity: win.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
        width: grid.width + 36
        height: grid.height + header.height + 46
        color: Theme.panelBg
        border.color: Theme.surface1
        border.width: 1

        MouseArea { anchors.fill: parent }  // clicks on the card don't cancel

        BarText {
            id: header
            x: 18
            y: 14
            text: "\u{f05c2}  Windows"
            color: Theme.mauve
            font.weight: Font.Bold
        }
        BarText {
            anchors.right: parent.right
            anchors.rightMargin: 18
            y: 16
            text: "release Super to switch  ·  Esc cancel"
            color: Theme.overlay0
            font.pixelSize: 11
        }

        Grid {
            id: grid
            x: 18
            y: header.y + header.height + 14
            columns: win.cols
            spacing: 10

            Repeater {
                model: win.wins
                Rectangle {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool selected: index === win.sel
                    width: win.tileW
                    height: win.tileH + 34
                    color: selected ? Theme.surface0 : ta.containsMouse ? "#80313244" : "transparent"
                    border.color: selected ? Theme.mauve : "transparent"
                    border.width: 2

                    // live preview, letterboxed into the tile
                    Item {
                        id: shot
                        x: 6; y: 6
                        width: parent.width - 12
                        height: win.tileH - 6
                        clip: true
                        ScreencopyView {
                            anchors.centerIn: parent
                            captureSource: win.open ? win.toplevel(tile.modelData.address) : null
                            live: win.shown
                            constraintSize: Qt.size(shot.width, shot.height)
                        }
                    }
                    BarText {
                        anchors.right: shot.right
                        anchors.top: shot.top
                        anchors.margins: 4
                        padding: 3
                        leftPadding: 6; rightPadding: 6
                        text: tile.modelData.workspace.name
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: Theme.mantle
                        Rectangle { anchors.fill: parent; z: -1; color: tile.selected ? Theme.mauve : Theme.overlay0 }
                    }

                    Row {
                        x: 8
                        y: win.tileH + 6
                        spacing: 8
                        width: parent.width - 16
                        IconImage {
                            id: appIcon
                            implicitSize: 18
                            source: win.icon(tile.modelData)
                            visible: source != ""
                        }
                        BarText {
                            width: parent.width - (appIcon.visible ? 26 : 0)
                            anchors.verticalCenter: appIcon.verticalCenter
                            text: tile.modelData.title || tile.modelData.class
                            elide: Text.ElideRight
                            font.pixelSize: 12
                            color: tile.selected ? Theme.text : Theme.subtext0
                        }
                    }

                    MouseArea {
                        id: ta
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.activate(tile.index)
                    }
                }
            }
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

// Workspace overview (Super+Tab): every monitor is a column, its workspaces are
// the rows, with live previews of the windows where they really are.
//   qs ipc call overview toggle
// Click a window or workspace to go there, drag a window to another workspace to
// move it. Arrows / Tab + Enter work too, 1-4 picks a row, Esc closes.
PanelWindow {
    id: win

    property bool open: false
    property var geo: ({})          // hyprctl clients by address (no 0x)
    property var papers: ({})       // wallpaper path by monitor name
    property int selCol: 0
    property int selRow: 0
    property var drag: null         // { address, w, h, wsId } while dragging a window
    property point dragPos
    property int dropId: -1         // workspace under the dragged window

    // monitors left to right, as on the desk
    readonly property var columns: Hyprland.monitors.values.slice().sort((a, b) => a.x - b.x)
    function rowsOf(mon) {
        return Hyprland.workspaces.values
            .filter(ws => ws.id > 0 && ws.monitor === mon)
            .sort((a, b) => a.id - b.id);
    }
    readonly property int rowCount: Math.max(1, ...columns.map(m => rowsOf(m).length))

    // one tile size for all, as big as fits
    readonly property int gap: 16
    readonly property int tileW: Math.floor(Math.min(
        (width * 0.92 - (columns.length - 1) * gap * 2) / Math.max(1, columns.length),
        (height * 0.86 - 40 - (rowCount - 1) * gap) / rowCount * 16 / 9))
    readonly property int tileH: Math.floor(tileW * 9 / 16)

    function toggle() {
        if (open) { close(); return; }
        const fm = Hyprland.focusedMonitor;
        const s = fm ? Quickshell.screens.find(x => x.name === fm.name) : null;
        if (s) screen = s;
        selCol = Math.max(0, columns.indexOf(fm));
        selRow = fm ? Math.max(0, rowsOf(fm).indexOf(fm.activeWorkspace)) : 0;
        pointer = null;
        refresh();
        wallpapers.running = true;
        open = true;
        keys.forceActiveFocus();
    }
    function close() {
        open = false;
        drag = null;
        dropId = -1;
    }
    function goWorkspace(ws) {
        close();
        if (ws) Hyprland.dispatch(`hl.dsp.focus({ workspace = "${ws.id}" })`);
    }
    function goWindow(address) {
        close();
        Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${address}" })`);
    }
    function moveWindow(address, wsId) {
        Hyprland.dispatch(`hl.dsp.window.move({ workspace = "${wsId}", window = "address:0x${address}", follow = false })`);
        settle.restart();
    }
    function selected() {
        const m = columns[selCol];
        return m ? rowsOf(m)[selRow] : null;
    }
    function moveSel(dc, dr) {
        selCol = (selCol + dc + columns.length) % columns.length;
        const n = Math.max(1, rowsOf(columns[selCol]).length);
        selRow = dr === 0 ? Math.min(selRow, n - 1) : (selRow + dr + n) % n;
    }
    // the pointer selects only once it moves, not by resting where the overview opens
    property var pointer: null
    function hover(p, col, row) {
        const moved = pointer && Math.hypot(p.x - pointer.x, p.y - pointer.y) > 4;
        if (!pointer) pointer = p;
        if (moved) { selCol = col; selRow = row; }
    }
    function icon(c) {
        const e = DesktopEntries.heuristicLookup(c.class) ?? DesktopEntries.heuristicLookup(c.initialClass);
        return e ? Quickshell.iconPath(e.icon, true) : "";
    }

    IpcHandler {
        target: "overview"
        function toggle(): void { win.toggle(); }
    }

    // ── window positions ──
    property bool again: false
    function refresh() {
        if (clients.running) again = true;
        else clients.running = true;
    }
    Process {
        id: clients
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list;
                try { list = JSON.parse(this.text); } catch (e) { return; }
                const g = {};
                for (const c of list)
                    if (c.mapped && !c.hidden) g[c.address.replace(/^0x/, "")] = c;
                win.geo = g;
            }
        }
        onExited: if (win.again) { win.again = false; settle.restart(); }
    }
    Timer { id: settle; interval: 60; onTriggered: win.refresh() }
    Connections {
        target: Hyprland
        enabled: win.open
        function onRawEvent(e) {
            if (/^(openwindow|closewindow|movewindow|changefloatingmode|fullscreen|togglegroup)/.test(e.name)) settle.restart();
        }
    }

    Process {
        id: wallpapers
        command: ["awww", "query"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = {};
                for (const line of this.text.split("\n")) {
                    const m = line.match(/^[^:]*: ([^:]+): .*displaying: image: (.+)$/);
                    if (m) p[m[1]] = m[2];
                }
                win.papers = p;
            }
        }
    }

    visible: open
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-overview"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "#9911111b"      // crust; Hyprland blurs behind it (hypr/cfg/rules.lua)

    // click outside the tiles closes
    MouseArea { anchors.fill: parent; onClicked: win.close() }

    Item {
        id: keys
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) win.close();
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) win.goWorkspace(win.selected());
            else if (e.key === Qt.Key_Left) win.moveSel(-1, 0);
            else if (e.key === Qt.Key_Right) win.moveSel(1, 0);
            else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) win.moveSel(0, -1);
            else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) win.moveSel(0, 1);
            else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) {
                const m = win.columns[win.selCol];
                const ws = m ? win.rowsOf(m)[e.key - Qt.Key_1] : null;
                if (ws) win.goWorkspace(ws);
            }
            else return;
            e.accepted = true;
        }
    }

    // only exists while open, so nothing is captured in the background
    Loader {
        id: content
        anchors.centerIn: parent
        active: win.open
        sourceComponent: Row {
            id: grid
            spacing: win.gap * 2

            // the workspace id at a point in window coordinates, or -1
            function workspaceAt(p) {
                for (let c = 0; c < cols.count; c++) {
                    const col = cols.itemAt(c);
                    for (let r = 0; r < col.tiles.count; r++) {
                        const t = col.tiles.itemAt(r);
                        const q = t.mapFromItem(null, p.x, p.y);
                        if (q.x >= 0 && q.y >= 0 && q.x < t.width && q.y < t.height) return t.modelData.id;
                    }
                }
                return -1;
            }

            Repeater {
                id: cols
                model: win.columns
                Column {
                    id: column
                    required property var modelData
                    required property int index
                    readonly property var mon: modelData
                    readonly property alias tiles: tileRep
                    spacing: win.gap

                    BarText {
                        height: 24
                        text: "\u{f0379}  " + column.mon.name
                        color: column.mon === Hyprland.focusedMonitor ? Theme.mauve : Theme.subtext0
                        font.weight: Font.Bold
                    }

                    Repeater {
                        id: tileRep
                        model: win.rowsOf(column.mon)
                        Rectangle {
                            id: tile
                            required property var modelData
                            required property int index
                            readonly property bool active: column.mon.activeWorkspace === modelData
                            readonly property bool selected: win.selCol === column.index && win.selRow === index
                            readonly property bool dropping: win.drag !== null && win.dropId === modelData.id
                            // screen pixels to tile pixels (monitor size is in physical pixels)
                            readonly property real monW: column.mon.width / column.mon.scale
                            readonly property real monH: column.mon.height / column.mon.scale
                            readonly property real f: Math.min(width / monW, height / monH)

                            width: win.tileW
                            height: win.tileH
                            color: Theme.base

                            Image {
                                anchors.fill: parent
                                source: win.papers[column.mon.name] ? "file://" + win.papers[column.mon.name] : ""
                                sourceSize.width: 800
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                opacity: tile.active ? 0.6 : 0.3
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onPositionChanged: m => win.hover(mapToItem(null, m.x, m.y), column.index, tile.index)
                                onClicked: win.goWorkspace(tile.modelData)
                            }

                            Item {
                                id: desk
                                anchors.centerIn: parent
                                width: tile.monW * tile.f
                                height: tile.monH * tile.f
                                clip: true

                                Repeater {
                                    model: ScriptModel {
                                        values: Hyprland.toplevels.values.filter(t => {
                                            const c = win.geo[t.address.replace(/^0x/, "")];
                                            return c && c.workspace.id === tile.modelData.id;
                                        })
                                    }
                                    Rectangle {
                                        id: preview
                                        required property var modelData
                                        readonly property string address: modelData.address.replace(/^0x/, "")
                                        // the last known geometry, kept while the window goes away
                                        readonly property var c: win.geo[address] ?? { at: [0, 0], size: [0, 0], floating: false, focusHistoryID: 0, class: "", initialClass: "" }
                                        readonly property bool dragged: win.drag !== null && win.drag.address === address
                                        x: (c.at[0] - column.mon.x) * tile.f
                                        y: (c.at[1] - column.mon.y) * tile.f
                                        width: c.size[0] * tile.f
                                        height: c.size[1] * tile.f
                                        // floating over tiled, recently used on top
                                        z: (c.fullscreen ? 20000 : c.floating ? 10000 : 0) - c.focusHistoryID
                                        opacity: dragged ? 0.25 : 1
                                        color: Theme.mantle

                                        ScreencopyView {
                                            anchors.fill: parent
                                            captureSource: preview.modelData.wayland
                                            live: true
                                        }
                                        Rectangle {
                                            anchors.fill: parent
                                            color: "transparent"
                                            border.width: 1
                                            border.color: pa.containsMouse ? Theme.mauve : Theme.surface1
                                        }
                                        IconImage {
                                            anchors.centerIn: parent
                                            implicitSize: Math.min(36, parent.width * 0.5, parent.height * 0.5)
                                            source: win.icon(preview.c)
                                            visible: source != ""
                                        }

                                        MouseArea {
                                            id: pa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            preventStealing: true
                                            cursorShape: win.drag ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                            property point start
                                            onPressed: m => start = Qt.point(m.x, m.y)
                                            onPositionChanged: m => {
                                                if (!pressed) { win.hover(mapToItem(null, m.x, m.y), column.index, tile.index); return; }
                                                if (!win.drag) {
                                                    if (Math.hypot(m.x - start.x, m.y - start.y) < 8) return;
                                                    win.drag = { address: preview.address, w: preview.width, h: preview.height,
                                                                 wsId: tile.modelData.id, source: preview.modelData.wayland };
                                                }
                                                const p = pa.mapToItem(null, m.x, m.y);
                                                win.dragPos = Qt.point(p.x - start.x, p.y - start.y);
                                                win.dropId = grid.workspaceAt(p);
                                            }
                                            onReleased: {
                                                const d = win.drag, to = win.dropId;
                                                if (!d) { win.goWindow(preview.address); return; }
                                                win.drag = null;
                                                win.dropId = -1;
                                                if (to > 0 && to !== d.wsId) win.moveWindow(d.address, to);
                                            }
                                            onCanceled: { win.drag = null; win.dropId = -1; }
                                        }
                                    }
                                }
                            }

                            // workspace number (1-4 on each monitor, like Super+1-4)
                            BarText {
                                anchors { left: parent.left; top: parent.top; margins: 6 }
                                padding: 2
                                leftPadding: 7; rightPadding: 7
                                text: String(tile.index + 1)
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: tile.active ? Theme.mantle : Theme.text
                                Rectangle { anchors.fill: parent; z: -1; color: tile.active ? Theme.mauve : Theme.surface0 }
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: tile.dropping ? "#33cba6f7" : "transparent"
                                border.width: tile.selected || tile.dropping ? 2 : 1
                                border.color: tile.selected || tile.dropping ? Theme.mauve : Theme.surface1
                            }
                        }
                    }
                }
            }
        }
    }

    // the window being dragged
    Rectangle {
        visible: win.drag !== null
        x: win.dragPos.x
        y: win.dragPos.y
        width: win.drag ? win.drag.w : 0
        height: win.drag ? win.drag.h : 0
        color: Theme.mantle
        opacity: 0.9
        ScreencopyView {
            anchors.fill: parent
            captureSource: win.drag ? win.drag.source : null
            live: true
        }
        Rectangle { anchors.fill: parent; color: "transparent"; border.color: Theme.mauve; border.width: 2 }
    }

    BarText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 18
        text: "click to go there  ·  drag a window to move it  ·  arrows + Enter  ·  Esc close"
        color: Theme.overlay0
        font.pixelSize: 11
    }
}

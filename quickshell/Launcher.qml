import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

// App launcher, clipboard history, calculator and emoji picker in one window (replaces fuzzel),
// under the bar on the focused monitor, styled like the dropdowns.
//   qs ipc call launcher toggle apps|clipboard|calc|emoji
// Keys: type to search, Up/Down (Ctrl+J/K) to move, Enter to choose, Tab to switch
// mode, Shift+Delete removes a clipboard entry, Ctrl+Shift+Delete twice clears
// the whole history, Esc closes.
// In Apps, typing a sum (e.g. 12*7 or =sqrt(2)) shows the answer on top.
// In Emoji, Enter copies the emoji; the ones you use most come first.
PanelWindow {
    id: win

    property bool open: false
    property string mode: "apps"
    readonly property var modes: ["apps", "clipboard", "calc", "emoji"]
    property int sel: 0

    function show(m) {
        const fm = Hyprland.focusedMonitor;
        const s = fm ? Quickshell.screens.find(x => x.name === fm.name) : null;
        if (s) screen = s;
        mode = m || "apps";
        wipeArmed = false;
        input.text = "";
        sel = 0;
        if (mode === "clipboard") clipLoad.running = true;
        open = true;
        input.forceActiveFocus();
    }
    function close() { open = false; }

    IpcHandler {
        target: "launcher"
        function toggle(m: string): void {
            if (win.open && (m === "" || m === win.mode)) win.close();
            else win.show(m);
        }
    }

    visible: open
    anchors.top: true
    margins.top: 6
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    implicitWidth: 580
    implicitHeight: frame.height

    // click outside closes; started a beat late or the focus change cancels it
    property bool grabReady: false
    onOpenChanged: { grabReady = false; if (open) grabDelay.restart(); }
    Timer { id: grabDelay; interval: 120; onTriggered: win.grabReady = win.open }
    HyprlandFocusGrab {
        windows: [win]
        active: win.open && win.grabReady
        onCleared: win.close()
    }

    // ── apps ──
    FileView {
        path: Quickshell.statePath("launcher.json")
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter(); }
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: store
            property var launches: ({})    // desktop id -> times launched
            property var emojiUse: ({})    // emoji -> times picked
        }
    }

    // fuzzy score of query q in string s; -1 if it doesn't match
    function score(q, s) {
        if (!s) return -1;
        s = s.toLowerCase();
        if (s.startsWith(q)) return 100 - s.length / 100;
        const i = s.indexOf(q);
        if (i > 0) return (/[\s\-_.]/.test(s[i - 1]) ? 80 : 60) - i / 100;
        let j = 0, gaps = 0, last = -1;
        for (let k = 0; k < s.length && j < q.length; k++) {
            if (s[k] === q[j]) { if (last >= 0) gaps += k - last - 1; last = k; j++; }
        }
        return j === q.length ? Math.max(1, 40 - gaps) : -1;
    }

    readonly property var apps: DesktopEntries.applications.values.filter(a => !a.noDisplay)
    function appResults(q) {
        const n = id => store.launches[id] || 0;
        if (q === "")
            return apps.slice().sort((a, b) => (n(b.id) - n(a.id)) || a.name.localeCompare(b.name));
        const out = [];
        for (const a of apps) {
            const s = Math.max(score(q, a.name), score(q, a.genericName) - 10,
                               Math.max(-1, ...a.keywords.map(k => score(q, k))) - 15, score(q, a.id) - 20);
            if (s >= 0) out.push({ a: a, s: s + Math.min(20, Math.log2(1 + n(a.id)) * 4) });
        }
        return out.sort((x, y) => y.s - x.s).map(x => x.a);
    }
    function launch(a) {
        const l = Object.assign({}, store.launches);
        l[a.id] = (l[a.id] || 0) + 1;
        store.launches = l;
        a.execute();
        close();
    }

    // ── calculator ──
    property var history: []          // [{ expr, result }], newest first
    property real ans: 0
    function calc(expr) {
        let e = expr.trim().replace(/^=/, "").replace(/,/g, ".");
        if (e === "" || !/^[\d\s.+\-*\/()%^a-z]*$/i.test(e)) return null;
        // start with an operator to carry on from the last answer
        if (/^[+\-*\/%^]/.test(e) && history.length) e = "ans" + e;
        const fns = { sqrt: "Math.sqrt", sin: "Math.sin", cos: "Math.cos", tan: "Math.tan",
                      log: "Math.log10", ln: "Math.log", abs: "Math.abs", round: "Math.round",
                      floor: "Math.floor", ceil: "Math.ceil", pi: "Math.PI", ans: "(" + ans + ")" };
        const words = e.match(/[a-z]+/gi) || [];
        if (words.some(w => !(w.toLowerCase() in fns))) return null;
        e = e.replace(/[a-z]+/gi, w => fns[w.toLowerCase()]).replace(/\^/g, "**");
        try {
            const r = Function('"use strict"; return (' + e + ");")();
            return typeof r === "number" && isFinite(r) ? +r.toPrecision(12) : null;
        } catch (err) { return null; }
    }
    // in Apps, only treat it as a sum if there's an operator in it
    function looksLikeMath(q) { return /^=/.test(q) || /[\d)]\s*[+\-*\/%^]\s*[\d(a-z]/i.test(q); }
    function copy(text) { Quickshell.execDetached(["wl-copy", "--", String(text)]); }

    // ── clipboard ──
    property var clips: []            // [{ id, text, line }]
    Process {
        id: clipLoad
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: win.clips = this.text.split("\n").filter(l => l !== "").map(l => {
                const t = l.indexOf("\t");
                return { id: l.slice(0, t), text: l.slice(t + 1), line: l };
            })
        }
    }
    function pasteClip(c) {
        Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "_", c.id]);
        close();
    }
    // clear all: first press arms it, a second within 4 s wipes the history
    property bool wipeArmed: false
    Timer { id: disarm; interval: 4000; onTriggered: win.wipeArmed = false }
    function wipeClips() {
        if (!wipeArmed) { wipeArmed = true; disarm.restart(); return; }
        wipeArmed = false;
        Quickshell.execDetached(["cliphist", "wipe"]);
        clips = [];
    }
    function deleteClip(c) {
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\n" "$1" | cliphist delete', "_", c.line]);
        clips = clips.filter(x => x !== c);
    }

    // ── emoji (emoji.json, made by scripts/make-emoji.py) ──
    property var emoji: []            // [{ e, n: name, a: shortcodes, k: shortcodes as words }]
    FileView {
        path: Quickshell.shellDir + "/emoji.json"
        onLoaded: {
            try {
                win.emoji = JSON.parse(text()).map(x => Object.assign(x, { k: x.a.join(" ").replace(/_/g, " ") }));
            } catch (e) {}
        }
    }
    function emojiResults(q) {
        const n = x => store.emojiUse[x.e] || 0;
        if (q === "") {
            const used = emoji.filter(x => n(x) > 0).sort((a, b) => n(b) - n(a)).slice(0, 12);
            return used.concat(emoji.filter(x => n(x) === 0));
        }
        const out = [];
        for (const x of emoji) {
            // whole name first, then the start of a word, then anywhere in the shortcodes
            const name = x.n.toLowerCase();
            const s = name === q ? 4 : name.startsWith(q) ? 3
                : (" " + name).includes(" " + q) || (" " + x.k).includes(" " + q) ? 2
                : name.includes(q) || x.k.includes(q) ? 1 : 0;
            if (s > 0) out.push({ x: x, s: s * 100 + Math.min(50, n(x)) });
        }
        return out.sort((a, b) => b.s - a.s).map(o => o.x);
    }
    function pickEmoji(x) {
        const u = Object.assign({}, store.emojiUse);
        u[x.e] = (u[x.e] || 0) + 1;
        store.emojiUse = u;
        copy(x.e);
        close();
    }

    // ── results for the current mode ──
    // each row: { icon (name or glyph), title, sub, run(), del() }
    readonly property var rows: {
        if (!open) return [];
        const q = input.text.trim().toLowerCase();
        if (mode === "calc") {
            const r = calc(input.text);
            const out = r === null ? [] : [{ glyph: "\u{f00ec}", title: "= " + r, sub: "Enter copies the answer", run: () => {
                win.history = [{ expr: input.text.trim(), result: r }].concat(win.history).slice(0, 20);
                win.ans = r;
                win.copy(r);
                input.text = "";
            } }];
            return out.concat(history.map(h => ({ glyph: "\u{f0e0d}", title: h.result, sub: h.expr, run: () => win.copy(h.result) })));
        }
        if (mode === "emoji") {
            return emojiResults(q).slice(0, 80).map(x => ({
                glyph: x.e, emoji: true, title: x.n, sub: x.a.map(a => ":" + a + ":").join("  "),
                run: () => win.pickEmoji(x)
            }));
        }
        if (mode === "clipboard") {
            const cs = q === "" ? clips : clips.filter(c => c.text.toLowerCase().includes(q));
            return cs.slice(0, 200).map(c => ({
                glyph: c.text.startsWith("[[ binary data") ? "\u{f02e9}" : "\u{f014c}",
                title: c.text.replace(/\s+/g, " "), sub: "", run: () => win.pasteClip(c), del: () => win.deleteClip(c)
            }));
        }
        let out = [];
        if (q !== "" && looksLikeMath(input.text)) {
            const r = calc(input.text);
            if (r !== null) out.push({ glyph: "\u{f00ec}", title: "= " + r, sub: "Enter copies the answer", run: () => { win.copy(r); win.close(); } });
        }
        return out.concat(appResults(q).slice(0, 50).map(a => ({
            icon: a.icon, title: a.name, sub: a.genericName || a.comment, run: () => win.launch(a)
        })));
    }
    onRowsChanged: sel = Math.min(sel, Math.max(0, rows.length - 1))

    function move(d) {
        if (rows.length === 0) return;
        sel = (sel + d + rows.length) % rows.length;
        list.positionViewAtIndex(sel, ListView.Contain);
    }
    function cycle(d) {
        const m = modes[(modes.indexOf(mode) + d + modes.length) % modes.length];
        show(m);
    }

    Rectangle {
        id: frame
        width: parent.width
        height: col.implicitHeight + 28
        color: Theme.panelBg
        border.color: Theme.surface1
        border.width: 1

        Column {
            id: col
            x: 14
            y: 14
            width: parent.width - 28
            spacing: 10

            // mode tabs, and Clear all in Clipboard mode
            Item {
                width: parent.width
                height: tabs.height

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: win.mode === "clipboard" && win.clips.length > 0
                    width: wipeLbl.implicitWidth + 20
                    height: 22
                    color: win.wipeArmed || wa.containsMouse ? Theme.red : Theme.surface0
                    BarText {
                        id: wipeLbl
                        anchors.centerIn: parent
                        text: win.wipeArmed ? "Click again to clear history" : "Clear all"
                        font.pixelSize: 12
                        color: win.wipeArmed || wa.containsMouse ? Theme.mantle : Theme.text
                    }
                    MouseArea {
                        id: wa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.wipeClips()
                    }
                }

            Row {
                id: tabs
                spacing: 18
                Repeater {
                    model: [{ m: "apps", t: "\u{f003b}  Apps" }, { m: "clipboard", t: "\u{f014c}  Clipboard" }, { m: "calc", t: "\u{f00ec}  Calculator" }, { m: "emoji", t: "\u{f01f5}  Emoji" }]
                    BarText {
                        required property var modelData
                        text: modelData.t
                        color: win.mode === modelData.m ? Theme.mauve : ta.containsMouse ? Theme.text : Theme.overlay0
                        font.weight: win.mode === modelData.m ? Font.Bold : Font.Medium
                        font.pixelSize: 13
                        MouseArea {
                            id: ta
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.show(parent.modelData.m)
                        }
                    }
                }
            }

            }

            // search field
            Rectangle {
                width: parent.width
                height: 34
                color: Theme.base
                border.width: 1
                border.color: input.text !== "" ? Theme.mauve : Theme.surface1

                BarText {
                    id: prompt
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.mode === "calc" ? "\u{f00ec}" : "\u{f0349}"
                    color: Theme.mauve
                }
                TextInput {
                    id: input
                    anchors.left: prompt.right
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.text
                    selectionColor: Theme.surface1
                    selectedTextColor: Theme.text
                    font.family: Theme.font
                    font.pixelSize: 14
                    clip: true
                    onTextChanged: win.sel = 0

                    BarText {
                        visible: input.text === ""
                        text: win.mode === "apps" ? "Search apps, or type a sum"
                            : win.mode === "clipboard" ? "Search clipboard history"
                            : win.history.length ? "Sum, or start with + - * / to use the last answer" : "Type a sum, e.g. 12*7 or sqrt(2)"
                        color: Theme.overlay0
                        font.pixelSize: 14
                    }

                    Keys.onPressed: e => {
                        const ctrl = e.modifiers & Qt.ControlModifier;
                        if (e.key === Qt.Key_Escape) win.close();
                        else if (e.key === Qt.Key_Down || (ctrl && e.key === Qt.Key_J)) win.move(1);
                        else if (e.key === Qt.Key_Up || (ctrl && e.key === Qt.Key_K)) win.move(-1);
                        else if (e.key === Qt.Key_PageDown) win.move(Math.min(8, win.rows.length - 1 - win.sel));
                        else if (e.key === Qt.Key_PageUp) win.move(-Math.min(8, win.sel));
                        else if (e.key === Qt.Key_Tab) win.cycle(1);
                        else if (e.key === Qt.Key_Backtab) win.cycle(-1);
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (win.rows[win.sel]) win.rows[win.sel].run(); }
                        else if (e.key === Qt.Key_Delete && ctrl && (e.modifiers & Qt.ShiftModifier)) { if (win.mode === "clipboard") win.wipeClips(); }
                        else if (e.key === Qt.Key_Delete && (e.modifiers & Qt.ShiftModifier)) { const r = win.rows[win.sel]; if (r && r.del) r.del(); }
                        else return;
                        e.accepted = true;
                    }
                }
            }

            BarText {
                visible: win.rows.length === 0
                text: win.mode === "calc" ? (input.text === "" ? "" : "Not a sum I can work out")
                    : win.mode === "clipboard" ? (win.clips.length ? "Nothing matches" : "Clipboard history is empty")
                    : "No apps match"
                color: Theme.overlay0
                font.pixelSize: 12
            }

            ListView {
                id: list
                width: parent.width
                height: Math.min(contentHeight, 8 * 42)
                visible: win.rows.length > 0
                clip: true
                model: win.rows
                currentIndex: win.sel
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool current: index === win.sel
                    width: list.width
                    height: 42
                    color: current ? Theme.surface0 : "transparent"

                    readonly property string iconSrc: !modelData.icon ? ""
                        : modelData.icon.startsWith("/") ? modelData.icon
                        : Quickshell.iconPath(modelData.icon, true)
                    IconImage {
                        id: appIcon
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        visible: row.iconSrc !== ""
                        implicitSize: 24
                        source: row.iconSrc
                    }
                    BarText {
                        x: 8
                        width: 24
                        horizontalAlignment: Text.AlignHCenter
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !appIcon.visible
                        text: row.modelData.glyph || "\u{f08c6}"
                        font.pixelSize: row.modelData.emoji ? 20 : 16
                        color: row.current ? Theme.mauve : Theme.subtext0
                    }
                    Column {
                        x: 44
                        width: parent.width - 52
                        anchors.verticalCenter: parent.verticalCenter
                        BarText {
                            width: parent.width
                            text: row.modelData.title
                            elide: Text.ElideRight
                            font.pixelSize: 13
                            color: row.current ? Theme.mauve : Theme.text
                            font.weight: row.current ? Font.Bold : Font.Medium
                        }
                        BarText {
                            width: parent.width
                            visible: text !== ""
                            text: row.modelData.sub || ""
                            elide: Text.ElideRight
                            font.pixelSize: 11
                            color: Theme.overlay0
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: win.sel = row.index
                        onClicked: row.modelData.run()
                    }
                }
            }

            BarText {
                width: parent.width
                horizontalAlignment: Text.AlignRight
                text: win.mode === "clipboard" ? "Enter copy  ·  Shift+Del remove  ·  Ctrl+Shift+Del clear all  ·  Esc close"
                    : win.mode === "calc" ? "Enter copy  ·  Tab switch  ·  Esc close"
                    : win.mode === "emoji" ? "Enter copy  ·  Tab switch  ·  Esc close"
                    : "Enter open  ·  Tab switch  ·  Esc close"
                color: Theme.overlay0
                font.pixelSize: 10
            }
        }
    }
}

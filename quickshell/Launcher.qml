import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

// App launcher, clipboard history, calculator, emoji and wallpaper picker in one window (replaces fuzzel),
// under the bar on the focused monitor, styled like the dropdowns.
//   qs ipc call launcher toggle apps|clipboard|calc|emoji|wallpaper
// Keys: type to search, Up/Down (Ctrl+J/K) to move, Enter to choose, Tab to switch
// mode, Shift+Delete removes a clipboard entry, Ctrl+Shift+Delete twice clears
// the whole history, Esc closes.
// In Apps, typing a sum (e.g. 12*7 or =sqrt(2)) shows the answer on top.
// In Emoji, a grid by category like a phone's emoji keyboard: arrows move, Enter
// copies, the category icons jump; Recent, on the left, has your last picks.
// In Wallpapers, Enter or a click sets the picture on every monitor, with Shift only
// on this one (bin/wallpaper, which also does the lock and login screens).
PanelWindow {
    id: win

    property bool open: false
    property string mode: "apps"
    readonly property var modes: ["apps", "clipboard", "calc", "emoji", "wallpaper"]
    property int sel: 0

    function show(m) {
        const fm = Hyprland.focusedMonitor;
        const s = fm ? Quickshell.screens.find(x => x.name === fm.name) : null;
        if (s) screen = s;
        mode = m || "apps";
        wipeArmed = false;
        input.text = "";
        sel = 0;
        esel = 0;
        if (mode === "clipboard") clipLoad.running = true;
        if (mode === "wallpaper") { psel = 0; paperPlaced = false; paperList.running = true; paperQuery.running = true; }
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
    implicitWidth: 640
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
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter(); }
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: store
            property var launches: ({})    // desktop id -> times launched
            property var emojiUse: ({})    // emoji -> times picked (ranks search results)
            property var emojiRecent: []   // last picked emoji, newest first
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
    property var emoji: []            // [{ e, n: name, c: category, a: shortcodes, k: shortcodes as words }]
    FileView {
        path: Quickshell.shellDir + "/emoji.json"
        onLoaded: {
            try {
                win.emoji = JSON.parse(text()).map(x => Object.assign(x, { k: (x.a || []).join(" ").replace(/_/g, " ") }));
            } catch (e) {}
        }
    }
    readonly property var emojiCats: [
        { c: "recent", t: "Recent", g: "\u{f0150}" },
        { c: "smileys", t: "Smileys & people", g: "\u{f01f5}" },
        { c: "animals", t: "Animals & nature", g: "\u{f03e9}" },
        { c: "food", t: "Food & drink", g: "\u{f025a}" },
        { c: "activities", t: "Activities", g: "\u{f0806}" },
        { c: "travel", t: "Travel & places", g: "\u{f010b}" },
        { c: "objects", t: "Objects", g: "\u{f0336}" },
        { c: "symbols", t: "Symbols", g: "\u{f02d5}" },
        { c: "flags", t: "Flags", g: "\u{f023b}" }
    ]
    readonly property int emojiCols: 12
    property int esel: 0              // index into emojiItems

    function emojiResults(q) {
        const n = x => store.emojiUse[x.e] || 0;
        const out = [];
        for (const x of emoji) {
            // whole name first, then the start of a word, then anywhere in name or shortcodes
            const name = x.n.toLowerCase();
            const s = name === q ? 4 : name.startsWith(q) ? 3
                : (" " + name).includes(" " + q) || (" " + x.k).includes(" " + q) ? 2
                : name.includes(q) || x.k.includes(q) ? 1 : 0;
            if (s > 0) out.push({ x: x, s: s * 100 + Math.min(50, n(x)) });
        }
        return out.sort((a, b) => b.s - a.s).map(o => o.x);
    }
    // [{ c, t, items }]: the categories, or one section of search results
    readonly property var emojiSections: {
        if (!open || mode !== "emoji") return [];
        const q = input.text.trim().toLowerCase().replace(/:/g, "");
        if (q !== "") {
            const r = emojiResults(q);
            return r.length ? [{ c: "results", t: r.length + (r.length === 1 ? " match" : " matches"), items: r }] : [];
        }
        const byE = {};
        for (const x of emoji) byE[x.e] = x;
        const out = [];
        for (const cat of emojiCats) {
            if (cat.c === "recent") {
                // always there, so the tab stays put; says what it's for while empty
                const items = store.emojiRecent.map(e => byE[e]).filter(x => x);
                out.push({ c: cat.c, t: items.length ? cat.t : "Recent  ·  emoji you copy show up here", items: items });
                continue;
            }
            const items = emoji.filter(x => x.c === cat.c);
            if (items.length) out.push({ c: cat.c, t: cat.t, items: items });
        }
        return out;
    }
    readonly property var emojiItems: [].concat(...emojiSections.map(s => s.items))
    // the grid's lines: a header per section, then rows of emojiCols: { h, c } or { start, end, c }
    readonly property var emojiLines: {
        const out = [];
        let i = 0;
        for (const sec of emojiSections) {
            out.push({ h: sec.t, c: sec.c });
            for (let k = 0; k < sec.items.length; k += emojiCols)
                out.push({ start: i + k, end: i + Math.min(k + emojiCols, sec.items.length), c: sec.c });
            i += sec.items.length;
        }
        return out;
    }
    onEmojiItemsChanged: esel = Math.min(esel, Math.max(0, emojiItems.length - 1))

    function emojiLineOf(i) {
        return emojiLines.findIndex(l => l.h === undefined && i >= l.start && i < l.end);
    }
    // dx moves along, dy moves by lines (keeping the column, skipping headers)
    function emojiMove(dx, dy) {
        const n = emojiItems.length;
        if (n === 0) return;
        let i = esel;
        if (dx) i = Math.max(0, Math.min(n - 1, i + dx));
        if (dy) {
            let L = emojiLineOf(i);
            const col = i - emojiLines[L].start;
            for (let k = 0; k < Math.abs(dy); k++) {
                let M = L + Math.sign(dy);
                while (M >= 0 && M < emojiLines.length && emojiLines[M].h !== undefined) M += Math.sign(dy);
                if (M < 0 || M >= emojiLines.length) break;
                L = M;
            }
            i = Math.min(emojiLines[L].start + col, emojiLines[L].end - 1);
        }
        esel = i;
        let L = emojiLineOf(i);
        // show the section header too when on a section's first line
        if (L > 0 && emojiLines[L - 1].h !== undefined) L--;
        egrid.positionViewAtIndex(emojiLineOf(i), ListView.Contain);
        if (L !== emojiLineOf(i) && egrid.indexAt(10, egrid.contentY + 1) >= L) egrid.positionViewAtIndex(L, ListView.Beginning);
    }
    function emojiJump(c) {
        const L = emojiLines.findIndex(l => l.h !== undefined && l.c === c);
        if (L < 0) return;
        egrid.positionViewAtIndex(L, ListView.Beginning);
        const next = emojiLines[L + 1];
        if (next && next.h === undefined) esel = next.start;
    }
    function pickEmoji(x) {
        if (!x) return;
        const u = Object.assign({}, store.emojiUse);
        u[x.e] = (u[x.e] || 0) + 1;
        store.emojiUse = u;
        store.emojiRecent = [x.e].concat(store.emojiRecent.filter(e => e !== x.e)).slice(0, 3 * emojiCols);
        copy(x.e);
        close();
    }

    // ── wallpapers (bin/wallpaper) ──
    property var papers: []           // paths
    property var paperOn: ({})        // path -> monitors showing it
    property int psel: 0
    property bool paperPlaced: false  // the selection has been put on the current picture
    readonly property int paperCols: 3
    Process {
        id: paperList
        command: ["wallpaper", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = this.text.split("\n").filter(x => x !== "");
                if (l.join("\n") !== win.papers.join("\n")) win.papers = l;
                win.placePaper();
            }
        }
    }
    Process {
        id: paperQuery
        command: ["awww", "query"]
        stdout: StdioCollector {
            onStreamFinished: {
                const on = {};
                for (const line of this.text.split("\n")) {
                    const m = line.match(/^[^:]*: ([^:]+): .*displaying: image: (.+)$/);
                    if (m) on[m[2]] = (on[m[2]] || []).concat(m[1]);
                }
                win.paperOn = on;
                win.placePaper();
            }
        }
    }
    readonly property var paperItems: {
        if (!open || mode !== "wallpaper") return [];
        const q = input.text.trim().toLowerCase();
        return papers.filter(p => paperName(p).toLowerCase().includes(q));
    }
    onPaperItemsChanged: psel = Math.min(psel, Math.max(0, paperItems.length - 1))
    function paperName(p) { return p.split("/").pop().replace(/\.[^.]+$/, ""); }
    // start on this monitor's picture
    function placePaper() {
        if (paperPlaced || !screen || input.text !== "") return;
        const i = paperItems.findIndex(p => (paperOn[p] || []).includes(screen.name));
        if (i < 0) return;
        paperPlaced = true;
        psel = i;
        pgrid.positionViewAtIndex(i, GridView.Contain);
    }
    function paperMove(d) {
        const i = psel + d;
        if (i < 0 || i >= paperItems.length) return;
        psel = i;
        pgrid.positionViewAtIndex(i, GridView.Contain);
    }
    function pickPaper(p, onlyHere) {
        if (!p) return;
        Quickshell.execDetached(["wallpaper", "set", p].concat(onlyHere ? [screen.name] : []));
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
        if (mode === "emoji" || mode === "wallpaper") return [];   // the grids have their own models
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
                        text: win.wipeArmed ? "Click again" : "Clear all"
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
                    model: [{ m: "apps", t: "\u{f003b}  Apps" }, { m: "clipboard", t: "\u{f014c}  Clipboard" }, { m: "calc", t: "\u{f00ec}  Calculator" }, { m: "emoji", t: "\u{f01f5}  Emoji" }, { m: "wallpaper", t: "\u{f02e9}  Wallpapers" }]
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
                    onTextChanged: { win.sel = 0; win.esel = 0; win.psel = 0; egrid.positionViewAtBeginning(); }

                    BarText {
                        visible: input.text === ""
                        text: win.mode === "apps" ? "Search apps, or type a sum"
                            : win.mode === "clipboard" ? "Search clipboard history"
                            : win.mode === "emoji" ? "Search emoji, e.g. heart or :tada:"
                            : win.mode === "wallpaper" ? "Search wallpapers"
                            : win.history.length ? "Sum, or start with + - * / to use the last answer" : "Type a sum, e.g. 12*7 or sqrt(2)"
                        color: Theme.overlay0
                        font.pixelSize: 14
                    }

                    Keys.onPressed: e => {
                        const ctrl = e.modifiers & Qt.ControlModifier;
                        if (win.mode === "emoji") {
                            let done = true;
                            if (e.key === Qt.Key_Left) win.emojiMove(-1, 0);
                            else if (e.key === Qt.Key_Right) win.emojiMove(1, 0);
                            else if (e.key === Qt.Key_Up || (ctrl && e.key === Qt.Key_K)) win.emojiMove(0, -1);
                            else if (e.key === Qt.Key_Down || (ctrl && e.key === Qt.Key_J)) win.emojiMove(0, 1);
                            else if (e.key === Qt.Key_PageUp) win.emojiMove(0, -5);
                            else if (e.key === Qt.Key_PageDown) win.emojiMove(0, 5);
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.pickEmoji(win.emojiItems[win.esel]);
                            else done = false;
                            if (done) { e.accepted = true; return; }
                        }
                        if (win.mode === "wallpaper") {
                            let done = true;
                            if (e.key === Qt.Key_Left) win.paperMove(-1);
                            else if (e.key === Qt.Key_Right) win.paperMove(1);
                            else if (e.key === Qt.Key_Up || (ctrl && e.key === Qt.Key_K)) win.paperMove(-win.paperCols);
                            else if (e.key === Qt.Key_Down || (ctrl && e.key === Qt.Key_J)) win.paperMove(win.paperCols);
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.pickPaper(win.paperItems[win.psel], e.modifiers & Qt.ShiftModifier);
                            else done = false;
                            if (done) { e.accepted = true; return; }
                        }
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
                visible: win.mode === "emoji" ? win.emojiItems.length === 0
                    : win.mode === "wallpaper" ? win.paperItems.length === 0 : win.rows.length === 0
                text: win.mode === "emoji" ? (win.emoji.length ? "No emoji match" : "emoji.json is missing: run scripts/make-emoji.py")
                    : win.mode === "wallpaper" ? (win.papers.length ? "Nothing matches" : "No pictures in ~/Pictures/Wallpapers")
                    : win.mode === "calc" ? (input.text === "" ? "" : "Not a sum I can work out")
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

            // ── emoji grid ──
            // category bar
            Row {
                visible: win.mode === "emoji" && input.text === ""
                width: parent.width
                id: catBar
                readonly property var cats: win.emojiCats.filter(c => win.emojiSections.some(s => s.c === c.c))
                // the section of the line at the top of the grid (at the very bottom, the
                // last one); before the grid has drawn, the selected emoji's
                readonly property string current: {
                    const lines = win.emojiLines;
                    if (!lines.length) return "";
                    if (egrid.contentHeight > egrid.height && egrid.atYEnd) return lines[lines.length - 1].c;
                    const L = egrid.indexAt(10, egrid.contentY + 4);
                    if (L >= 0 && lines[L]) return lines[L].c;
                    const sel = win.emojiItems[win.esel];
                    return sel ? (win.emojiSections.find(s => s.items.includes(sel)) || {}).c || "" : "";
                }
                Repeater {
                    model: catBar.cats
                    Rectangle {
                        required property var modelData
                        readonly property bool active: catBar.current === modelData.c
                        width: catBar.width / catBar.cats.length
                        height: 30
                        color: ca.containsMouse ? Theme.surface0 : "transparent"
                        BarText {
                            anchors.centerIn: parent
                            text: parent.modelData.g
                            font.pixelSize: 17
                            color: parent.active ? Theme.mauve : ca.containsMouse ? Theme.text : Theme.overlay0
                        }
                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 18
                            height: 2
                            visible: parent.active
                            color: Theme.mauve
                        }
                        MouseArea {
                            id: ca
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.emojiJump(parent.modelData.c)
                        }
                    }
                }
            }

            ListView {
                id: egrid
                visible: win.mode === "emoji" && win.emojiItems.length > 0
                width: parent.width
                height: 330
                clip: true
                model: win.emojiLines
                boundsBehavior: Flickable.StopAtBounds
                // load lines well ahead so scrolling and category jumps don't stutter
                cacheBuffer: 600

                delegate: Item {
                    id: line
                    required property var modelData
                    width: egrid.width
                    height: modelData.h !== undefined ? 28 : egrid.width / win.emojiCols

                    BarText {
                        visible: line.modelData.h !== undefined
                        x: 4
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 5
                        text: line.modelData.h || ""
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: Theme.overlay0
                    }
                    Row {
                        visible: line.modelData.h === undefined
                        Repeater {
                            model: line.modelData.h === undefined ? line.modelData.end - line.modelData.start : 0
                            Rectangle {
                                id: cell
                                required property int index
                                readonly property int i: line.modelData.start + index
                                readonly property bool current: i === win.esel
                                width: line.height
                                height: line.height
                                color: current ? Theme.surface0 : "transparent"
                                border.width: current ? 1 : 0
                                border.color: Theme.mauve
                                Text {
                                    anchors.centerIn: parent
                                    text: win.emojiItems[cell.i] ? win.emojiItems[cell.i].e : ""
                                    font.family: "Noto Color Emoji"
                                    font.pixelSize: 26
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: win.esel = cell.i
                                    onClicked: win.pickEmoji(win.emojiItems[cell.i])
                                }
                            }
                        }
                    }
                }
            }

            // what's selected: name and shortcodes
            Row {
                visible: win.mode === "emoji" && win.emojiItems.length > 0
                width: parent.width
                height: 30
                spacing: 10
                readonly property var cur: win.emojiItems[win.esel]
                id: einfo
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: einfo.cur ? einfo.cur.e : ""
                    font.family: "Noto Color Emoji"
                    font.pixelSize: 22
                }
                BarText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: einfo.cur ? einfo.cur.n : ""
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: Theme.text
                }
                BarText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(0, einfo.width - x)
                    elide: Text.ElideRight
                    text: einfo.cur && einfo.cur.a ? einfo.cur.a.map(a => ":" + a + ":").join("  ") : ""
                    font.pixelSize: 11
                    color: Theme.overlay0
                }
            }

            // ── wallpaper grid ──
            GridView {
                id: pgrid
                visible: win.mode === "wallpaper" && win.paperItems.length > 0
                width: parent.width
                height: Math.min(Math.ceil(count / win.paperCols), 3) * cellHeight
                cellWidth: Math.floor(width / win.paperCols)
                cellHeight: Math.round((cellWidth - 12) * 9 / 16) + 36
                clip: true
                model: win.paperItems
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: paper
                    required property string modelData
                    required property int index
                    readonly property bool current: index === win.psel
                    readonly property var on: win.paperOn[modelData] || []
                    width: pgrid.cellWidth
                    height: pgrid.cellHeight
                    color: current ? Theme.surface0 : "transparent"
                    border.width: current ? 1 : 0
                    border.color: Theme.mauve

                    Rectangle {
                        id: thumb
                        x: 6; y: 6
                        width: parent.width - 12
                        height: parent.height - 36
                        color: Theme.base
                        Image {
                            anchors.fill: parent
                            source: "file://" + encodeURI(paper.modelData).replace(/#/g, "%23").replace(/\?/g, "%3F")
                            sourceSize.width: 400
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            clip: true
                        }
                        // where it's showing now
                        BarText {
                            visible: paper.on.length > 0
                            anchors { right: parent.right; top: parent.top; margins: 4 }
                            padding: 2
                            leftPadding: 6; rightPadding: 6
                            text: paper.on.length >= Quickshell.screens.length ? "\u{f012c}" : paper.on.join("  ")
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: Theme.mantle
                            Rectangle { anchors.fill: parent; z: -1; color: Theme.mauve }
                        }
                    }
                    BarText {
                        x: 8
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 7
                        width: parent.width - 16
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                        text: win.paperName(paper.modelData)
                        font.pixelSize: 11
                        color: paper.current ? Theme.mauve : Theme.subtext0
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // not onEntered: the pointer may just be resting where the grid opens
                        onPositionChanged: win.psel = paper.index
                        onClicked: m => win.pickPaper(paper.modelData, m.modifiers & Qt.ShiftModifier)
                    }
                }
            }

            BarText {
                width: parent.width
                horizontalAlignment: Text.AlignRight
                text: win.mode === "clipboard" ? "Enter copy  ·  Shift+Del remove  ·  Ctrl+Shift+Del clear all  ·  Esc close"
                    : win.mode === "calc" ? "Enter copy  ·  Tab switch  ·  Esc close"
                    : win.mode === "emoji" ? "Arrows move  ·  Enter copy  ·  Tab switch  ·  Esc close"
                    : win.mode === "wallpaper" ? "Enter all monitors  ·  Shift+Enter only this one  ·  Tab switch  ·  Esc close"
                    : "Enter open  ·  Tab switch  ·  Esc close"
                color: Theme.overlay0
                font.pixelSize: 10
            }
        }
    }
}

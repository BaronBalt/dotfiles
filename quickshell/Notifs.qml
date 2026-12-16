pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// The notification daemon (replaces swaync). Keeps the history shown in the
// bell dropdown, the pop-ups currently on screen, and do-not-disturb.
//   qs ipc call notifications toggleDnd | clearAll | dismissApp <app name>
Singleton {
    id: root

    property var list: []      // [{ n, time }], newest first
    property var popups: []    // entries on screen, newest first; e.until = 0 means stay
    readonly property int count: list.length
    readonly property bool dnd: store.dnd
    property real now: Date.now()   // ticks for "5m ago"
    readonly property int maxPopups: 4

    function toggleDnd() { store.dnd = !store.dnd; }
    function clearAll() { for (const e of list.slice()) e.n.dismiss(); }

    // click on a notification: run its default action, else just dismiss it
    function activate(e) {
        const def = e.n.actions.find(a => a.identifier === "default");
        if (def) def.invoke();
        if (!def || !e.n.resident) dismiss(e);
    }
    // cards get a copy of their entry (Repeater models copy JS objects), so
    // entries are always looked up by their notification
    function entry(n) { return list.find(x => x.n === n) ?? popups.find(x => x.n === n) ?? null; }
    function dismiss(e) { if (entry(e.n)) e.n.dismiss(); }

    // pop-up timeout: the app's own, else 5 s low / 10 s normal / stays for critical
    function timeout(n) {
        if (n.expireTimeout > 0) return n.expireTimeout * (n.expireTimeout < 100 ? 1000 : 1);
        return n.urgency === NotificationUrgency.Low ? 5000
             : n.urgency === NotificationUrgency.Critical ? 0 : 10000;
    }

    function add(n, quiet) {
        let e = list.find(x => x.n === n);   // an app replacing its notification
        if (e) e.time = Date.now();
        else {
            e = { n: n, time: Date.now(), until: 0, hold: false };
            n.closed.connect(() => root.remove(n));
        }
        list = [e].concat(list.filter(x => x !== e));
        if (!quiet && (!store.dnd || n.urgency === NotificationUrgency.Critical)) {
            const t = timeout(n);
            e.until = t > 0 ? Date.now() + t : 0;
            popups = [e].concat(popups.filter(x => x !== e)).slice(0, maxPopups);
        }
    }
    function remove(n) {
        list = list.filter(x => x.n !== n);
        popups = popups.filter(x => x.n !== n);
    }
    // hovering a pop-up holds it; it gets 2 more seconds after the pointer leaves
    function hold(c, on) {
        const e = popups.find(x => x.n === c.n);
        if (!e) return;
        e.hold = on;
        if (!on && e.until > 0) e.until = Math.max(e.until, Date.now() + 2000);
    }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        actionsSupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        imageSupported: true
        onNotification: n => {
            n.tracked = true;
            // carried over from before a bar reload: list it, don't pop it up again
            root.add(n, n.lastGeneration);
        }
    }

    // after a bar reload the server still holds the old notifications
    Component.onCompleted: {
        const old = server.trackedNotifications.values;
        list = old.map(n => {
            n.closed.connect(() => root.remove(n));
            return { n: n, time: Date.now(), until: 0, hold: false };
        }).reverse();
    }

    Timer {
        interval: 250
        repeat: true
        running: root.popups.length > 0
        onTriggered: {
            const t = Date.now();
            const keep = root.popups.filter(e => e.hold || e.until === 0 || t < e.until);
            if (keep.length === root.popups.length) return;
            for (const e of root.popups)
                if (!keep.includes(e) && e.n.transient) e.n.expire();
            root.popups = keep;
        }
    }
    Timer {
        interval: 30000
        repeat: true
        running: true
        onTriggered: root.now = Date.now()
    }

    function ago(t) {
        const s = (now - t) / 1000;
        if (s < 60) return "Now";
        if (s < 3600) return Math.floor(s / 60) + "m ago";
        if (s < 86400) return Math.floor(s / 3600) + "h ago";
        return Math.floor(s / 86400) + "d ago";
    }

    IpcHandler {
        target: "notifications"
        function toggleDnd(): void { root.toggleDnd(); }
        function clearAll(): void { root.clearAll(); }
        // e.g. qs ipc call notifications dismissApp Screenshot
        function dismissApp(app: string): void { for (const e of root.list.filter(x => x.n.appName === app)) e.n.dismiss(); }
    }

    FileView {
        path: Quickshell.statePath("notifications.json")
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter(); }
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: store
            property bool dnd: false
        }
    }
}

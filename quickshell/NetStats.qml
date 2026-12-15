pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Live download/upload rate of the interface carrying the default route,
// sampled every second from /proc/net/dev, with the last minute of history.
Singleton {
    id: root
    property string iface: ""
    property real rx: 0           // bytes/s
    property real tx: 0
    property real rxTotal: 0      // bytes since boot
    property real txTotal: 0
    property var rxHist: []
    property var txHist: []
    readonly property int capacity: 60
    property var prev: null

    FileView { id: route; path: "/proc/net/route"; blockLoading: true }
    FileView { id: dev; path: "/proc/net/dev"; blockLoading: true }

    function push(arr, v) {
        const a = arr.concat([v]);
        return a.length > capacity ? a.slice(a.length - capacity) : a;
    }

    // "1.2 MB/s"; bytes in, decimal units like most speed tests
    function rate(b) {
        if (b >= 1e9) return (b / 1e9).toFixed(1) + " GB/s";
        if (b >= 1e6) return (b / 1e6).toFixed(1) + " MB/s";
        if (b >= 1e3) return (b / 1e3).toFixed(0) + " kB/s";
        return Math.round(b) + " B/s";
    }
    function size(b) {
        if (b >= 1e12) return (b / 1e12).toFixed(2) + " TB";
        if (b >= 1e9) return (b / 1e9).toFixed(1) + " GB";
        if (b >= 1e6) return (b / 1e6).toFixed(0) + " MB";
        return (b / 1e3).toFixed(0) + " kB";
    }

    function sample() {
        route.reload();
        dev.reload();
        // default route = destination 00000000; take the lowest metric
        let best = null;
        for (const l of route.text().split("\n").slice(1)) {
            const f = l.trim().split(/\s+/);
            if (f.length > 6 && f[1] === "00000000" && (best === null || +f[6] < +best[6])) best = f;
        }
        const name = best ? best[0] : "";
        if (name !== iface) {
            iface = name;
            prev = null;
            rxHist = [];
            txHist = [];
        }
        const line = dev.text().split("\n").find(l => l.trim().startsWith(name + ":"));
        if (!name || !line) { rx = tx = 0; return; }
        const f = line.split(":")[1].trim().split(/\s+/);
        const now = Date.now(), r = +f[0], t = +f[8];
        if (prev) {
            const dt = (now - prev.time) / 1000;
            rx = Math.max(0, (r - prev.r) / dt);
            tx = Math.max(0, (t - prev.t) / dt);
            rxHist = push(rxHist, rx);
            txHist = push(txHist, tx);
        }
        prev = { time: now, r: r, t: t };
        rxTotal = r;
        txTotal = t;
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }
}

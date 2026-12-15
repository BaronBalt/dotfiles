pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Night light (hyprsunset) state shared by the bar button and its dropdown on
// every monitor. Temperature and brightness are saved, so turning it on again
// (or logging in) uses the last values. While hyprsunset runs, changes go to it
// live over IPC instead of restarting it.
//
// Schedule: when enabled it switches on at onAt and off at offAt (minutes after
// midnight; the window may cross midnight). It only acts when the window starts
// or ends, so switching it by hand in between sticks until the next boundary.
Singleton {
    id: root
    property bool running: false
    readonly property int temperature: store.temperature
    readonly property int gamma: store.gamma

    readonly property int minTemp: 1500
    readonly property int maxTemp: 6500

    readonly property bool scheduled: store.scheduled
    readonly property int onAt: store.onAt
    readonly property int offAt: store.offAt
    readonly property bool inWindow: inWindowAt(clock.date)

    function turnOn() {
        // guarded so a schedule tick can never start a second instance
        Quickshell.execDetached(["sh", "-c",
            "pgrep -x hyprsunset >/dev/null || exec hyprsunset -t " + temperature + " -g " + gamma]);
        running = true;
    }
    function turnOff() {
        Quickshell.execDetached(["pkill", "-x", "hyprsunset"]);
        running = false;
    }
    function toggle() { running ? turnOff() : turnOn(); }

    function setScheduled(on) {
        store.scheduled = on;
        lastWindow = null;   // re-evaluate: enabling inside the window turns it on now
        file.writeAdapter();
        evaluate();
    }
    function setOnAt(m) { store.onAt = (m + 1440) % 1440; lastWindow = null; file.writeAdapter(); evaluate(); }
    function setOffAt(m) { store.offAt = (m + 1440) % 1440; lastWindow = null; file.writeAdapter(); evaluate(); }

    function inWindowAt(d) {
        const m = d.getHours() * 60 + d.getMinutes();
        return onAt <= offAt ? (m >= onAt && m < offAt) : (m >= onAt || m < offAt);
    }
    function fmt(m) { return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0"); }

    // null = not evaluated yet (startup / settings changed)
    property var lastWindow: null
    property bool loaded: false

    function evaluate() {
        if (!loaded || !scheduled) return;
        const w = inWindow;
        if (lastWindow === null) {
            // startup or schedule just changed: only switch on if inside the window,
            // never force it off (it may have been turned on by hand)
            if (w && !running) turnOn();
        } else if (w !== lastWindow) {
            w ? turnOn() : turnOff();
        }
        lastWindow = w;
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    onInWindowChanged: evaluate()

    function setTemperature(k) {
        store.temperature = Math.round(Math.max(minTemp, Math.min(maxTemp, k)) / 50) * 50;
        push.restart();
    }
    function setGamma(g) {
        store.gamma = Math.round(Math.max(20, Math.min(100, g)));
        push.restart();
    }

    // debounce: slider drags would otherwise fire dozens of hyprctl calls
    Timer {
        id: push
        interval: 60
        onTriggered: {
            file.writeAdapter();
            if (!root.running) return;
            Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", String(root.temperature)]);
            Quickshell.execDetached(["hyprctl", "hyprsunset", "gamma", String(root.gamma)]);
        }
    }

    FileView {
        id: file
        path: Quickshell.statePath("nightlight.json")
        onLoaded: { root.loaded = true; root.evaluate(); }
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound) writeAdapter();
            root.loaded = true;
            root.evaluate();
        }

        JsonAdapter {
            id: store
            property int temperature: 2700
            property int gamma: 100
            property bool scheduled: false
            property int onAt: 22 * 60
            property int offAt: 6 * 60 + 30
        }
    }

    // notice hyprsunset being started/stopped outside the bar
    Process {
        id: check
        command: ["pgrep", "-x", "hyprsunset"]
        onExited: code => root.running = code === 0
    }
    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: check.running = true
    }
}

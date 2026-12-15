pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Wireless headset battery via headsetcontrol (supports the Audeze Maxwell).
// Polls once a minute. `available` stays false if headsetcontrol isn't
// installed or the headset is off, and everything that uses it hides itself.
Singleton {
    id: root
    property bool installed: true
    property bool available: false
    property bool charging: false
    property int level: -1
    property string device: ""

    readonly property bool low: available && !charging && level >= 0 && level <= 20

    function refresh() { if (installed && !poll.running) poll.running = true; }

    Process {
        id: poll
        // exit 127 means headsetcontrol isn't installed; polling stops until the bar restarts
        command: ["sh", "-c", "command -v headsetcontrol >/dev/null || exit 127; exec headsetcontrol -b -o json"]
        stdout: StdioCollector {
            onStreamFinished: {
                let dev = null;
                try {
                    const d = JSON.parse(this.text);
                    dev = (d.devices || []).find(x => x.status !== "failure" && x.battery) ?? null;
                } catch (e) {}
                const b = dev ? dev.battery : null;
                root.available = b !== null && b.status !== "BATTERY_UNAVAILABLE" && b.level >= 0;
                root.charging = b !== null && b.status === "BATTERY_CHARGING";
                root.level = b ? b.level : -1;
                root.device = dev ? (dev.device || dev.product || "") : "";
            }
        }
        onExited: code => {
            if (code === 127) {
                root.installed = false;
                root.available = false;
            }
        }
    }
    Timer {
        interval: 60000
        running: root.installed
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    function glyph() {
        if (charging) return "\u{f0084}";
        const steps = ["\u{f007a}", "\u{f007b}", "\u{f007c}", "\u{f007d}", "\u{f007e}", "\u{f007f}", "\u{f0080}", "\u{f0081}", "\u{f0082}", "\u{f0079}"];
        return steps[Math.max(0, Math.min(9, Math.ceil(level / 10) - 1))];
    }
}

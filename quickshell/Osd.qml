pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// On-screen display state (replaces swayosd). Shows on any change to the
// default output/input volume or mute, a change of default output device, or
// a brightness step via IPC:
//   qs ipc call osd brightness up|down     (brightnessctl; laptops)
// OsdWindow.qml draws it under the bar of the focused monitor.
Singleton {
    id: root

    property bool shown: false
    property string icon: ""
    property string label: ""
    property real value: 0         // 0..1
    property bool muted: false
    property string extra: ""      // right of the label, e.g. headset battery

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [root.sink, root.source] }

    // PipeWire reports every value once at startup; don't flash the OSD for that
    property bool armed: false
    Timer { running: true; interval: 2500; onTriggered: root.armed = true }

    function name(node) { return node ? (node.description || node.nickname || node.name) : ""; }

    function showSink() {
        if (!armed || !sink || !sink.audio) return;
        const v = sink.audio.volume, m = sink.audio.muted;
        icon = m ? "\u{f0581}" : v < 0.34 ? "\u{f057f}" : v < 0.67 ? "\u{f0580}" : "\u{f057e}";
        label = name(sink);
        extra = HeadsetBattery.available && HeadsetBattery.level >= 0 && /headset|maxwell|audeze/i.test(label)
            ? "\u{f02cb} " + HeadsetBattery.level + "%" : "";
        value = v;
        muted = m;
        pop();
    }
    function showSource() {
        if (!armed || !source || !source.audio) return;
        const m = source.audio.muted;
        icon = m ? "\u{f036d}" : "\u{f036c}";
        label = name(source) + (m ? "  ·  muted" : "");
        extra = "";
        value = source.audio.volume;
        muted = m;
        pop();
    }
    function showBrightness(pct) {
        icon = pct < 34 ? "\u{f00de}" : pct < 67 ? "\u{f00df}" : "\u{f00e0}";
        label = "Brightness";
        extra = "";
        value = pct / 100;
        muted = false;
        pop();
    }

    function pop() {
        shown = true;
        hide.restart();
    }
    Timer { id: hide; interval: 1500; onTriggered: root.shown = false }

    Connections {
        target: root.sink ? root.sink.audio : null
        function onVolumeChanged() { root.showSink(); }
        function onMutedChanged() { root.showSink(); }
    }
    Connections {
        target: root.source ? root.source.audio : null
        function onMutedChanged() { root.showSource(); }
    }
    onSinkChanged: showSink()   // switched output device

    // brightness: step with brightnessctl, then show the new level
    Process {
        id: bright
        stdout: StdioCollector {
            onStreamFinished: {
                const f = this.text.trim().split(",");   // device,class,current,percent,max
                if (f.length >= 4) root.showBrightness(parseInt(f[3]));
            }
        }
    }
    IpcHandler {
        target: "osd"
        function brightness(dir: string): void {
            bright.command = ["brightnessctl", "-m", "-e4", "-n2", "set", dir === "down" ? "5%-" : "5%+"];
            bright.running = true;
        }
    }
}

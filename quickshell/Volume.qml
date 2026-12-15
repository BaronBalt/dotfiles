import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Default sink: icon by level, tooltip "desc: N%", scroll ±1%, middle-click mute.
// Left click (sound dropdown) and right click (pavucontrol) are wired up in Bar.qml.
Module {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false

    PwObjectTracker {
        objects: [root.sink]
    }

    text: {
        if (!ready || muted) return "\u{f0581}";
        const icons = ["\u{f057f}", "\u{f0580}", "\u{f057e}"];
        return icons[Math.min(2, Math.floor(volume * 3))];
    }
    tooltip: ready ? (sink.description || sink.nickname || sink.name) + ": " + Math.round(volume * 100) + "%" : ""

    onClicked: m => {
        if (m.button === Qt.MiddleButton && ready) sink.audio.muted = !sink.audio.muted;
    }
    onScrolled: delta => {
        if (!ready) return;
        sink.audio.volume = Math.max(0, Math.min(1, volume + (delta > 0 ? 0.01 : -0.01)));
    }
}

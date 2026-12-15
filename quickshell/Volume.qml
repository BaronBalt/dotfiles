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

    readonly property string icon: {
        if (!ready || muted) return "\u{f0581}";
        const icons = ["\u{f057f}", "\u{f0580}", "\u{f057e}"];
        return icons[Math.min(2, Math.floor(volume * 3))];
    }
    // headset battery shows next to the icon only when it's getting low
    text: HeadsetBattery.low ? icon + " " + HeadsetBattery.level + "%" : icon
    label.color: HeadsetBattery.low && !hovered ? Theme.red : hovered ? Theme.mauve : Theme.text
    tooltip: (ready ? (sink.description || sink.nickname || sink.name) + ": " + Math.round(volume * 100) + "%" : "")
        + (HeadsetBattery.available ? "\n" + (HeadsetBattery.device || "Headset") + ": " + HeadsetBattery.level + "%" + (HeadsetBattery.charging ? " (charging)" : "") : "")

    onClicked: m => {
        if (m.button === Qt.MiddleButton && ready) sink.audio.muted = !sink.audio.muted;
    }
    onScrolled: delta => {
        if (!ready) return;
        sink.audio.volume = Math.max(0, Math.min(1, volume + (delta > 0 ? 0.01 : -0.01)));
    }
}

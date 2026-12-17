import QtQuick
import Quickshell.Io

// Port of scripts/catloop.sh: the Waycat glyph runs faster as CPU load rises and
// curls up asleep after 4 idle cycles. Frames: A-E awake, G-N asleep.
BarText {
    id: root
    readonly property var awakeFrames: ["A", "B", "C", "D", "E"]
    readonly property var sleepFrames: ["G", "H", "I", "J", "K", "L", "M", "N"]
    readonly property int sleepAfter: 4

    property var frames: awakeFrames
    property int frame: 0
    property int idleCount: 0
    property real speed: 0.22
    property var prev: null
    signal clicked()

    font.family: "Waycat"
    font.pixelSize: 20
    font.weight: Font.Bold
    leftPadding: 5
    rightPadding: 8
    height: Theme.barHeight
    text: frames[frame % frames.length]   // frame can be past the end for a moment when frames switch

    FileView {
        id: stat
        path: "/proc/stat"
        blockLoading: true
    }

    function sample() {
        stat.reload();
        const f = stat.text().split("\n")[0].trim().split(/\s+/).map(Number);
        const active = f[1] + f[2] + f[3];
        const total = active + f[4];
        let u = 0;
        if (prev) {
            const da = active - prev.active, dt = total - prev.total;
            if (dt > 0 && da >= 0) u = da / dt;
        }
        prev = { active, total };

        speed = Math.max(0.05, 0.22 - u * 0.10);
        idleCount = u < 0.02 ? idleCount + 1 : 0;
        frames = idleCount >= sleepAfter ? sleepFrames : awakeFrames;
    }

    Timer {
        running: true
        repeat: true
        interval: root.speed * 1000
        onTriggered: {
            if (root.frame + 1 >= root.frames.length) {
                root.sample();
                root.frame = 0;
            } else {
                root.frame++;
            }
        }
    }

    // mauve on hover, like the other bar buttons (Module.qml)
    color: area.containsMouse ? Theme.mauve : Theme.text

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Component.onCompleted: sample()
}

import QtQuick

// HH:MM picker. Hours step by 1, minutes by 5 (or 15 with Shift).
// Scroll over a number, or click the chevrons above/below it.
Row {
    id: root
    property int minutes: 0          // minutes after midnight
    property color accent: Theme.text
    signal changed(int m)

    spacing: 2

    component Spin: Column {
        id: spin
        property string value
        signal step(int dir, bool fine)

        IconButton {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ""
            font.pixelSize: 9
            normalColor: Theme.overlay0
            onClicked: spin.step(1, false)
        }
        BarText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: spin.value
            font.pixelSize: 20
            font.weight: Font.Bold
            color: root.accent

            WheelHandler {
                onWheel: e => spin.step(e.angleDelta.y > 0 ? 1 : -1, (e.modifiers & Qt.ShiftModifier) !== 0)
            }
        }
        IconButton {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ""
            font.pixelSize: 9
            normalColor: Theme.overlay0
            onClicked: spin.step(-1, false)
        }
    }

    Spin {
        value: String(Math.floor(root.minutes / 60)).padStart(2, "0")
        onStep: dir => root.changed(root.minutes + dir * 60)
    }
    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: ":"
        font.pixelSize: 20
        font.weight: Font.Bold
        color: root.accent
    }
    Spin {
        value: String(root.minutes % 60).padStart(2, "0")
        onStep: (dir, fine) => {
            const stepSize = fine ? 15 : 5;
            // snap to the step grid, then move
            const m = root.minutes % 60;
            const snapped = dir > 0 ? Math.floor(m / stepSize) * stepSize + stepSize : Math.ceil(m / stepSize) * stepSize - stepSize;
            root.changed(root.minutes - m + snapped);
        }
    }
}

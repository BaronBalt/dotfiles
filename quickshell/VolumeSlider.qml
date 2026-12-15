import QtQuick

// Flat slider, 0..1. Click/drag to set, scroll for ±2%. Emits moved(v); the
// owner writes the node volume, so the slider always shows the real value.
Item {
    id: root
    property real value: 0
    property color accent: Theme.mauve
    property bool dimmed: false
    property color trackColor: Theme.surface0   // "transparent" to show something behind it
    property bool showFill: true
    property color handleColor: dimmed ? Theme.overlay0 : accent
    signal moved(real v)

    implicitHeight: 16

    function clamp(v) { return Math.max(0, Math.min(1, v)); }

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        color: root.trackColor

        Rectangle {
            visible: root.showFill
            height: parent.height
            width: parent.width * root.clamp(root.value)
            color: root.dimmed ? Theme.overlay0 : root.accent
        }
    }

    Rectangle {
        width: 4
        height: 14
        anchors.verticalCenter: parent.verticalCenter
        x: (root.width - width) * root.clamp(root.value)
        color: area.containsMouse || area.pressed ? Theme.text : root.handleColor
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: m => root.moved(root.clamp((m.x - 4) / root.width))
        onPositionChanged: m => { if (pressed) root.moved(root.clamp((m.x - 4) / root.width)); }
        onWheel: w => root.moved(root.clamp(root.value + (w.angleDelta.y > 0 ? 0.02 : -0.02)))
    }
}

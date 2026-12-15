import QtQuick

// Label on the left, value on the right, thin fill bar underneath.
Column {
    id: root
    property string label
    property string value
    property real fraction: 0
    property color barColor: Theme.mauve

    spacing: 4

    Item {
        width: parent.width
        height: l.implicitHeight
        BarText { id: l; text: root.label; color: Theme.subtext0; font.pixelSize: 12 }
        BarText { anchors.right: parent.right; text: root.value; font.pixelSize: 12 }
    }

    Rectangle {
        width: parent.width
        height: 4
        color: Theme.surface0
        Rectangle {
            height: parent.height
            width: parent.width * Math.max(0, Math.min(1, root.fraction))
            color: root.barColor
            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        }
    }
}

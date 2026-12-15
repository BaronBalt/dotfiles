import QtQuick

// A clickable text module: padding 5px, margin-right 5px, mauve on hover (like the waybar CSS).
Item {
    id: root
    property alias text: label.text
    property alias label: label
    property string tooltip: ""
    property bool hovered: mouse.containsMouse
    signal clicked(var mouse)
    signal scrolled(int delta)

    implicitWidth: label.implicitWidth + 10
    implicitHeight: Theme.barHeight

    BarText {
        id: label
        anchors.centerIn: parent
        color: root.hovered ? Theme.mauve : Theme.text
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => root.clicked(m)
        onWheel: w => root.scrolled(w.angleDelta.y)
    }

    Tooltip {
        target: root
        text: root.tooltip
        shown: root.hovered
    }
}

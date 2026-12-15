import QtQuick

// Small square on/off switch.
Rectangle {
    id: root
    property bool checked: false
    property color accent: Theme.mauve
    signal toggled()

    width: 30
    height: 16
    color: checked ? accent : Theme.surface0
    Behavior on color { ColorAnimation { duration: 150 } }

    Rectangle {
        width: 10; height: 10
        y: 3
        x: root.checked ? root.width - width - 3 : 3
        color: root.checked ? Theme.mantle : Theme.overlay0
        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}

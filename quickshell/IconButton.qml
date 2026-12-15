import QtQuick

BarText {
    id: root
    property color normalColor: Theme.text
    signal clicked()

    color: area.containsMouse ? Theme.mauve : normalColor
    font.pixelSize: 15

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

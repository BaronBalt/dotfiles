import QtQuick

// Radio list of devices; click one to make it the default. Hidden when there's only one.
Column {
    id: root
    property var devices: []
    property var current: null
    signal picked(var node)

    visible: devices.length > 1
    width: parent ? parent.width : 0
    spacing: 2

    Repeater {
        model: root.devices

        Rectangle {
            id: row
            required property var modelData
            readonly property bool selected: modelData === root.current
            width: root.width
            height: 26
            color: area.containsMouse ? Theme.surface0 : "transparent"

            BarText {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: (row.selected ? "  " : "  ") + (row.modelData.description || row.modelData.nickname || row.modelData.name)
                color: row.selected ? Theme.mauve : Theme.subtext0
                font.pixelSize: 12
                elide: Text.ElideRight
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(row.modelData)
            }
        }
    }
}

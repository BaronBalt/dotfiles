import QtQuick
import Quickshell

// Hover tooltip that drops down below `target`, styled like waybar's tooltip block.
PopupWindow {
    id: tip
    required property Item target
    property string text: ""
    property bool shown: false

    anchor.item: target
    anchor.rect.width: target.width
    anchor.rect.height: target.height + 6
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom

    visible: shown && text !== ""
    color: "transparent"
    implicitWidth: label.implicitWidth + 16
    implicitHeight: label.implicitHeight + 10

    Rectangle {
        anchors.fill: parent
        color: Theme.panelBg
        border.color: Theme.surface1
        border.width: 1

        Text {
            id: label
            anchors.centerIn: parent
            text: tip.text
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }
}

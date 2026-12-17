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
    implicitWidth: lines.width + 16
    implicitHeight: lines.implicitHeight + 10

    // a tab splits a line in two: the part after it goes to the right edge
    readonly property var rows: text.split("\n").map(l => {
        const t = l.indexOf("\t");
        return t < 0 ? [l] : [l.slice(0, t), l.slice(t + 1).replace(/\t/g, "   ")];
    })

    Rectangle {
        anchors.fill: parent
        color: Theme.panelBg
        border.color: Theme.surface1
        border.width: 1

        Column {
            id: lines
            anchors.centerIn: parent
            // as wide as the widest line, with a gap between the two halves
            width: Math.max(0, ...children.map(c => c.natural || 0))
            Repeater {
                model: tip.rows
                Item {
                    required property var modelData
                    readonly property bool split: modelData.length > 1
                    readonly property real natural: left.implicitWidth + (split ? 24 + right.implicitWidth : 0)
                    width: lines.width
                    height: left.implicitHeight
                    Text {
                        id: left
                        text: parent.modelData[0] || " "
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                    Text {
                        id: right
                        anchors.right: parent.right
                        visible: parent.split
                        text: parent.modelData[1] || ""
                        color: Theme.subtext0
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                }
            }
        }
    }
}

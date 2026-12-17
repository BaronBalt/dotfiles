import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

// One notification, as a pop-up or in the bell dropdown. Click runs its default
// action (or dismisses it); the × appears on hover; action buttons along the bottom.
Rectangle {
    id: card
    required property var entry
    property bool popup: false
    readonly property var n: entry.n
    readonly property var buttons: n.actions.filter(a => a.identifier !== "default")
    // an icon name, a path or a URL; "" when a named icon isn't in the theme
    function resolve(s) {
        if (s === "") return "";
        if (s.startsWith("image://icon/")) s = s.slice(13);
        if (s.startsWith("/") || s.includes("://")) return s;
        return Quickshell.iconPath(s, true);
    }
    readonly property string picture: resolve(n.image)
    // screenshots (bin/screenshot) get a large preview instead of a thumbnail
    readonly property bool isShot: n.hints.category === "screenshot" && picture !== ""
    readonly property string icon: resolve(n.appIcon)

    width: parent ? parent.width : 380
    implicitHeight: content.implicitHeight + 20
    color: hover.hovered ? Theme.surface0 : Theme.panelBg
    border.width: 1
    border.color: n.urgency === NotificationUrgency.Critical ? Theme.red : Theme.surface1

    HoverHandler {
        id: hover
        onHoveredChanged: if (card.popup) Notifs.hold(card.entry, hovered)
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Notifs.activate(card.entry)
    }

    Row {
        id: content
        x: 12
        y: 10
        width: parent.width - 24
        spacing: 10

        // the notification's picture, else the app's icon
        Image {
            id: pic
            visible: card.picture !== "" && !card.isShot && status !== Image.Error
            width: 40
            height: 40
            source: card.picture
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        IconImage {
            id: appIcon
            visible: !pic.visible && card.icon !== ""
            implicitSize: 22
            source: card.icon
        }

        Column {
            width: parent.width - (pic.visible ? pic.width + 10 : appIcon.visible ? appIcon.width + 10 : 0)
            spacing: 2

            Item {
                width: parent.width
                height: summary.implicitHeight
                BarText {
                    id: summary
                    width: parent.width - time.implicitWidth - 30
                    text: card.n.summary || card.n.appName
                    elide: Text.ElideRight
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                BarText {
                    id: time
                    anchors.right: parent.right
                    anchors.rightMargin: 22
                    anchors.verticalCenter: parent.verticalCenter
                    text: Notifs.ago(card.entry.time)
                    color: Theme.overlay0
                    font.pixelSize: 11
                }
            }
            Text {
                width: parent.width
                visible: text !== ""
                text: card.n.body
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                maximumLineCount: card.popup ? 4 : 6
                elide: Text.ElideRight
                color: Theme.subtext0
                linkColor: Theme.mauve
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.Medium
                onLinkActivated: link => Qt.openUrlExternally(link)
            }
            Image {
                visible: card.isShot
                width: parent.width
                height: visible ? Math.min(200, implicitHeight * width / Math.max(1, implicitWidth)) : 0
                source: card.isShot ? card.picture : ""
                fillMode: Image.PreserveAspectFit
                horizontalAlignment: Image.AlignLeft
                asynchronous: true
                cache: false
                sourceSize.width: 720
            }
            // progress bar for apps that send one (volume, downloads)
            Rectangle {
                readonly property var v: card.n.hints.value
                visible: v !== undefined
                width: parent.width
                height: 4
                color: Theme.surface0
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(100, parent.v ?? 0)) / 100
                    height: parent.height
                    color: Theme.mauve
                }
            }
            Row {
                visible: card.buttons.length > 0
                topPadding: 6
                spacing: 4
                Repeater {
                    model: card.buttons
                    Rectangle {
                        id: btn
                        required property var modelData
                        width: lbl.implicitWidth + 20
                        height: 24
                        color: ba.containsMouse ? Theme.surface1 : Theme.surface0
                        BarText {
                            id: lbl
                            anchors.centerIn: parent
                            text: btn.modelData.text
                            color: ba.containsMouse ? Theme.mauve : Theme.text
                            font.pixelSize: 12
                        }
                        MouseArea {
                            id: ba
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                // invoking can close the notification and destroy this card
                                const e = card.entry, keep = card.n.resident;
                                btn.modelData.invoke();
                                if (!keep) Notifs.dismiss(e);
                            }
                        }
                    }
                }
            }
        }
    }

    // × (top right, on hover)
    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 6
        width: 20
        height: 20
        visible: hover.hovered
        color: xa.containsMouse ? Theme.surface1 : "transparent"
        BarText {
            anchors.centerIn: parent
            text: "\u{f0156}"
            color: xa.containsMouse ? Theme.red : Theme.overlay0
            font.pixelSize: 13
        }
        MouseArea {
            id: xa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Notifs.dismiss(card.entry)
        }
    }
}

import QtQuick
import Quickshell

// Left click opens the calendar (Bar.qml); right click toggles between
// 15-12-2026 14:03 and 15th December 2026 14:03.
Item {
    id: root
    property bool long: false
    signal clicked()

    implicitWidth: label.implicitWidth
    implicitHeight: Theme.barHeight

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    function suffix(d) {
        if (d >= 11 && d <= 13) return "th";
        switch (d % 10) {
            case 1: return "st";
            case 2: return "nd";
            case 3: return "rd";
            default: return "th";
        }
    }

    BarText {
        id: label
        anchors.centerIn: parent
        font.weight: Font.Bold
        color: mouse.containsMouse ? Theme.mauve : Theme.text
        text: {
            const d = clock.date;
            return root.long
                ? d.getDate() + root.suffix(d.getDate()) + " " + Qt.formatDateTime(d, "MMMM yyyy HH:mm")
                : Qt.formatDateTime(d, "dd-MM-yyyy HH:mm");
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => {
            if (m.button === Qt.RightButton) root.long = !root.long;
            else root.clicked();
        }
    }
}

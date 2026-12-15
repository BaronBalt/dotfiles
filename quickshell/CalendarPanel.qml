import QtQuick
import Quickshell

// Dropdown under the clock: live time with seconds, full date, and a month
// calendar (Monday first, ISO week numbers). Arrows or scroll change month;
// click the month name to jump back to today.
Dropdown {
    id: panel
    name: "calendar"
    alignCenter: true
    panelWidth: 300

    SystemClock {
        id: clock
        precision: panel.open ? SystemClock.Seconds : SystemClock.Minutes
    }

    readonly property date now: clock.date
    property int year: now.getFullYear()
    property int month: now.getMonth()
    onOpenChanged: if (open) {
        today();
        // refresh if the last fetch is older than 10 minutes
        if (Date.now() - Weather.updated.getTime() > 10 * 60 * 1000) Weather.refresh();
    }

    function today() { year = now.getFullYear(); month = now.getMonth(); }
    function shift(n) {
        const d = new Date(year, month + n, 1);
        year = d.getFullYear();
        month = d.getMonth();
    }
    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
        return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
    }
    function suffix(d) {
        if (d >= 11 && d <= 13) return "th";
        return ["th", "st", "nd", "rd"][d % 10] || "th";
    }
    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    // 6 weeks of dates starting on the Monday on/before the 1st
    readonly property var weeks: {
        const first = new Date(year, month, 1);
        const start = new Date(year, month, 1 - (first.getDay() + 6) % 7);
        const out = [];
        for (let w = 0; w < 6; w++) {
            const days = [];
            for (let i = 0; i < 7; i++)
                days.push(new Date(start.getFullYear(), start.getMonth(), start.getDate() + w * 7 + i));
            out.push(days);
        }
        return out;
    }

    // ── time & date ──
    Column {
        width: parent.width
        spacing: 2

        BarText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(panel.now, "HH:mm:ss")
            font.pixelSize: 30
            font.weight: Font.Bold
            color: Theme.mauve
        }
        BarText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(panel.now, "dddd") + " " + panel.now.getDate() + panel.suffix(panel.now.getDate())
                + " " + Qt.formatDate(panel.now, "MMMM yyyy")
        }
        BarText {
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property int dayOfYear: Math.round((new Date(panel.now.getFullYear(), panel.now.getMonth(), panel.now.getDate())
                - new Date(panel.now.getFullYear(), 0, 1)) / 86400000) + 1
            text: "Week " + panel.isoWeek(panel.now) + "  ·  Day " + dayOfYear
            color: Theme.subtext0
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }

    // ── weather ──
    Rectangle { visible: Weather.ready; width: parent.width; height: 1; color: Theme.surface0 }

    Item {
        id: weatherNow
        visible: Weather.ready
        width: parent.width
        height: wNow.implicitHeight

        readonly property bool night: {
            const hm = Qt.formatTime(panel.now, "HH:mm");
            return hm < Weather.sunrise || hm >= Weather.sunset;
        }

        Row {
            id: wNow
            spacing: 10
            BarText {
                anchors.verticalCenter: parent.verticalCenter
                text: Weather.glyph(Weather.code, weatherNow.night)
                font.pixelSize: 30
                color: Theme.blue
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                BarText {
                    text: Weather.temp + "°C  " + Weather.desc
                    font.weight: Font.Bold
                }
                BarText {
                    text: "Feels " + Weather.feels + "°  ·  \u{f058e} " + Weather.humidity + "%  ·  \u{f059d} " + Math.round(Weather.wind / 3.6) + " m/s"
                    color: Theme.subtext0
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
                BarText {
                    text: (Weather.place ? Weather.place + "  ·  " : "") + "\u{f059c} " + Weather.sunrise + "  \u{f059b} " + Weather.sunset
                    color: Theme.overlay0
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }
        }
    }

    Row {
        visible: Weather.ready
        width: parent.width
        Repeater {
            model: Weather.days
            Column {
                id: day
                required property var modelData
                required property int index
                width: parent.width / Math.max(1, Weather.days.length)
                spacing: 1
                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: day.index === 0 ? "Today" : Qt.formatDate(new Date(day.modelData.date + "T12:00"), "ddd")
                    color: Theme.subtext0
                    font.pixelSize: 11
                }
                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Weather.glyph(day.modelData.code, false)
                    font.pixelSize: 18
                    color: Theme.blue
                }
                BarText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: day.modelData.max + "° / " + day.modelData.min + "°"
                    font.pixelSize: 11
                }
            }
        }
    }

    Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

    // ── month nav ──
    Item {
        width: parent.width
        height: monthLabel.implicitHeight

        IconButton { anchors.left: parent.left; text: ""; font.pixelSize: 12; onClicked: panel.shift(-1) }
        IconButton {
            id: monthLabel
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(new Date(panel.year, panel.month, 1), "MMMM yyyy")
            font.pixelSize: 13
            font.weight: Font.Bold
            onClicked: panel.today()
        }
        IconButton { anchors.right: parent.right; text: ""; font.pixelSize: 12; onClicked: panel.shift(1) }
    }

    // ── grid ──
    Column {
        id: grid
        width: parent.width
        spacing: 2
        readonly property real cell: width / 8

        WheelHandler {
            onWheel: e => panel.shift(e.angleDelta.y > 0 ? -1 : 1)
        }

        Row {
            Repeater {
                model: ["Wk", "Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                BarText {
                    required property string modelData
                    required property int index
                    width: grid.cell
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.pixelSize: 11
                    color: index === 0 ? Theme.overlay0 : index >= 6 ? Theme.peach : Theme.subtext0
                }
            }
        }

        Repeater {
            model: panel.weeks

            Row {
                id: week
                required property var modelData

                BarText {
                    width: grid.cell
                    height: grid.cell * 0.8
                    horizontalAlignment: Text.AlignHCenter
                    text: panel.isoWeek(week.modelData[0])
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: Theme.overlay0
                }

                Repeater {
                    model: week.modelData

                    Rectangle {
                        id: day
                        required property var modelData
                        required property int index
                        readonly property bool inMonth: modelData.getMonth() === panel.month
                        readonly property bool isToday: panel.sameDay(modelData, panel.now)

                        width: grid.cell
                        height: grid.cell * 0.8
                        color: isToday ? Theme.mauve : "transparent"

                        BarText {
                            anchors.centerIn: parent
                            text: day.modelData.getDate()
                            font.pixelSize: 12
                            font.weight: day.isToday ? Font.Bold : Font.DemiBold
                            color: day.isToday ? Theme.mantle
                                 : !day.inMonth ? Theme.surface1
                                 : day.index >= 5 ? Theme.peach
                                 : Theme.text
                        }
                    }
                }
            }
        }
    }
}

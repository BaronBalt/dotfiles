import QtQuick
import QtQuick.Window

// SDDM login screen in the style of hyprlock.conf: the same square panel, clock and
// sleeping cat, which runs while the password is checked. SDDM opens one of these
// per monitor. The panel shows on the main monitor, and on any other monitor that
// has the keyboard, so typing always goes somewhere you can see.
Rectangle {
    id: root
    width: Screen.width
    height: Screen.height
    color: base

    readonly property color base: "#1e1e2e"
    readonly property color surface0: "#313244"
    readonly property color surface1: "#45475a"
    readonly property color overlay0: "#6c7086"
    readonly property color subtext0: "#a6adc8"
    readonly property color textColor: "#cdd6f4"
    readonly property color mauve: "#cba6f7"
    readonly property color red: "#f38ba8"
    readonly property color yellow: "#f9e2af"
    readonly property string font: "JetBrainsMono Nerd Font Propo"

    // ── which monitor ──
    function matches(s) {
        const want = config.MainMonitor || "";
        return want !== "" && ((s.model || "") + " " + (s.name || "")).indexOf(want) >= 0;
    }
    readonly property bool anyMatch: {
        const list = Qt.application.screens;
        for (let i = 0; i < list.length; i++) if (matches(list[i])) return true;
        return false;
    }
    readonly property bool isMain: anyMatch ? matches(Screen) : primaryScreen
    readonly property bool showPanel: isMain || Window.active

    // ── users and sessions ──
    property int userIndex: -1          // -1: the last user
    property int sessionIndex: Math.max(0, sessionModel.lastIndex)
    readonly property string user: {
        const n = users.count;
        if (userIndex < 0 && userModel.lastUser) return userModel.lastUser;
        const o = n > 0 ? users.objectAt(Math.max(0, userIndex)) : null;
        return o ? o.name : "";
    }
    readonly property string session: {
        const o = sessions.count > sessionIndex ? sessions.objectAt(sessionIndex) : null;
        return o ? o.name : "";
    }
    Instantiator {
        id: users
        model: userModel
        delegate: QtObject { property string name: model.name }
    }
    Instantiator {
        id: sessions
        model: sessionModel
        delegate: QtObject { property string name: model.name }
    }
    function nextUser() {
        let i = userIndex;
        if (i < 0) for (let k = 0; k < users.count; k++) if (users.objectAt(k).name === user) i = k;
        userIndex = (i + 1) % users.count;
        input.forceActiveFocus();
    }
    function nextSession() {
        sessionIndex = (sessionIndex + 1) % sessions.count;
        input.forceActiveFocus();
    }

    // ── logging in ──
    property bool busy: false
    property bool failed: false
    function login() {
        if (busy) return;
        failed = false;
        busy = true;
        giveUp.restart();
        sddm.login(user, input.text, sessionIndex);
    }
    function reset() {
        busy = false;
        giveUp.stop();
        input.text = "";
        input.forceActiveFocus();
    }
    Connections {
        target: sddm
        function onLoginFailed() { root.reset(); root.failed = true; }
        function onLoginSucceeded() { giveUp.stop(); }
    }
    // never stay locked if no answer comes
    Timer { id: giveUp; interval: 15000; onTriggered: root.reset() }

    onShowPanelChanged: input.forceActiveFocus()
    Component.onCompleted: input.forceActiveFocus()

    FontLoader { id: waycat; source: "Waycat.ttf" }

    component Label: Text {
        color: root.subtext0
        font.family: root.font
        font.pointSize: 12
        anchors.horizontalCenter: parent.horizontalCenter
        // like hyprlock's position: up from the middle of the screen
        property int up: 0
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -up
    }

    // blurred and darkened by bin/wallpaper
    Image {
        anchors.fill: parent
        source: config.Background ? "file://" + config.Background : ""
        fillMode: Image.PreserveAspectCrop
    }
    MouseArea { anchors.fill: parent; onClicked: input.forceActiveFocus() }

    // opacity, not visible: the password field must keep the keyboard focus
    Item {
        anchors.fill: parent
        opacity: root.showPanel ? 1 : 0
        enabled: root.showPanel

        Rectangle {
            anchors.centerIn: parent
            width: 460; height: 400
            color: "#ee181825"
            border.color: root.surface1
            border.width: 1
        }

        // the bar's cat: asleep, or running while the password is checked
        Label {
            id: cat
            up: 135
            property int frame: 0
            readonly property var frames: root.busy ? ["A", "B", "C", "D", "E"] : ["G", "H", "I", "J", "K", "L", "M", "N"]
            text: frames[frame % frames.length]
            color: root.mauve
            font.family: waycat.name
            font.pointSize: 34
            Timer {
                interval: root.busy ? 90 : 220
                running: true
                repeat: true
                onTriggered: cat.frame = (cat.frame + 1) % 40
            }
        }

        Label {
            id: time
            up: 60
            color: root.textColor
            font.pointSize: 64
            font.weight: Font.Bold
        }
        Label { id: date; up: 5; font.pointSize: 13 }
        Timer {
            interval: 1000
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: {
                const now = new Date(), en = Qt.locale("en_GB");
                time.text = now.toLocaleTimeString(en, "HH:mm");
                date.text = now.toLocaleDateString(en, "dddd d MMMM");
            }
        }

        Rectangle {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 25
            width: 400; height: 1
            color: root.surface0
        }

        Rectangle {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 75
            width: 400; height: 44
            color: root.base
            border.width: 1
            border.color: root.failed ? root.red : root.busy ? root.mauve : keyboard.capsLock ? root.yellow : root.surface1

            TextInput {
                id: input
                anchors.fill: parent
                anchors.margins: 10
                focus: true
                clip: true
                readOnly: root.busy
                echoMode: TextInput.Password
                passwordCharacter: "●"
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                color: root.textColor
                selectionColor: root.surface1
                font.family: root.font
                font.pointSize: 11
                cursorDelegate: Item {}
                onTextEdited: root.failed = false
                onAccepted: root.login()
                Keys.onEscapePressed: text = ""
            }
            Text {
                anchors.centerIn: parent
                visible: input.text === ""
                text: root.failed ? "Wrong password" : "Password"
                color: root.failed ? root.red : root.overlay0
                font.family: root.font
                font.pointSize: 11
            }
        }

        Label {
            up: -122
            visible: keyboard.capsLock
            text: "Caps Lock is on"
            color: root.yellow
            font.pointSize: 10
        }

        // user and session; click to change when there is more than one
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 162
            spacing: 26
            Choice { label: "\u{f0004}  " + root.user; many: users.count > 1; onPicked: root.nextUser() }
            Choice { label: "\u{f0379}  " + root.session; many: sessions.count > 1; onPicked: root.nextSession() }
        }

        // power, where hyprlock has the weather
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 235
            spacing: 34
            Power { icon: "\u{f04b2}"; label: "Suspend"; visible: sddm.canSuspend; onConfirmed: sddm.suspend() }
            Power { icon: "\u{f0709}"; label: "Reboot"; visible: sddm.canReboot; onConfirmed: sddm.reboot() }
            Power { icon: "\u{f0425}"; label: "Shut down"; visible: sddm.canPowerOff; onConfirmed: sddm.powerOff() }
        }
    }

    component Choice: Text {
        property string label
        property bool many: false
        signal picked()
        text: label
        color: many && ca.containsMouse ? root.mauve : root.overlay0
        font.family: root.font
        font.pointSize: 10
        MouseArea {
            id: ca
            anchors.fill: parent
            anchors.margins: -6
            enabled: parent.many
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.picked()
        }
    }

    // asks for a second click, like the bar's power dropdown
    component Power: Text {
        id: power
        property string icon
        property string label
        property bool armed: false
        signal confirmed()
        text: icon + "  " + (armed ? "Click again" : label)
        color: armed ? root.red : pa.containsMouse ? root.mauve : root.subtext0
        font.family: root.font
        font.pointSize: 12
        Timer { id: disarm; interval: 3000; onTriggered: power.armed = false }
        MouseArea {
            id: pa
            anchors.fill: parent
            anchors.margins: -8
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (power.armed) { power.armed = false; power.confirmed(); }
                else { power.armed = true; disarm.restart(); }
                input.forceActiveFocus();
            }
        }
    }
}

import QtQuick

// Night light button (always the moon). Left click opens the night
// light dropdown (Bar.qml), right click toggles it straight away.
Module {
    text: "\uf186"
    tooltip: (NightLight.running ? "Night light  ·  " + NightLight.temperature + " K" : "")
        + (NightLight.scheduled ? (NightLight.running ? "\n" : "") + "Schedule " + NightLight.fmt(NightLight.onAt) + " – " + NightLight.fmt(NightLight.offAt) : "")
    onClicked: m => { if (m.button === Qt.RightButton) NightLight.toggle(); }
}

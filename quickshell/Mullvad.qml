pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Mullvad VPN state for the bar icon (MullvadModule) and dropdown (MullvadPanel).
// The tunnel state streams from `mullvad status -j listen`; settings, login and
// the location list come from scripts/mullvad-info.py when the dropdown opens.
Singleton {
    id: root

    // tunnel: connected, connecting, disconnecting, disconnected, error; "" until known
    property string state: ""
    property var location: null         // country, city, hostname, ipv4, mullvad_exit_ip
    property bool lockedDown: false      // disconnected but blocking (lockdown mode)
    property string errorText: ""
    property bool blocking: false        // error state that blocks traffic
    readonly property bool available: state !== ""

    property var info: null              // mullvad-info.py snapshot
    readonly property bool loggedIn: info ? info.loggedIn : true
    // the account ran out: connecting would fail (and Mullvad may block traffic)
    readonly property bool expired: info !== null && info.loggedIn && info.expiry !== ""
        && Date.parse(info.expiry.replace(" ", "T").replace(" ", "")) < Date.now()
    readonly property bool canConnect: loggedIn && !expired
    readonly property bool busy: state === "connecting" || state === "disconnecting"
    readonly property bool up: state === "connected"

    Process {
        id: listen
        command: ["mullvad", "status", "-j", "listen"]
        running: true
        stdout: SplitParser { onRead: line => root.apply(line) }
        // the daemon restarted or isn't running: try again
        onExited: { root.state = ""; relisten.start(); }
    }
    Timer { id: relisten; interval: 5000; onTriggered: listen.running = true }

    function apply(line) {
        let j;
        try { j = JSON.parse(line); } catch (e) { return; }
        const d = j.details || {};
        state = j.state;
        if (d.location) location = d.location;
        else if (state !== "connected" && state !== "connecting") location = null;
        lockedDown = !!d.locked_down;
        blocking = state === "error" && !d.block_failure;
        errorText = state !== "error" ? "" : errorMessage(d.cause);
        if (state === "connected" || state === "disconnected") refresh();
    }

    function errorMessage(c) {
        if (!c) return "Something went wrong";
        const r = c.reason || "";
        if (r === "tunnel_parameter_error") {
            if (c.details === "no_matching_relay") return "No relay matches the chosen location";
            if (c.details === "no_wireguard_key") return "No WireGuard key: log in in the Mullvad app";
            return "Couldn't set up the tunnel";
        }
        if (r === "auth_failed") return "Account problem: check it in the Mullvad app";
        if (r === "is_offline") return "No network connection";
        return r.replace(/_/g, " ");
    }

    Process {
        id: poll
        command: [Quickshell.shellDir + "/scripts/mullvad-info.py"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.info = JSON.parse(this.text); } catch (e) {} }
        }
    }
    function refresh() { if (!poll.running) poll.running = true; }

    function run(args) {
        const p = runner.createObject(root, { command: ["mullvad"].concat(args) });
        p.running = true;
    }
    Component {
        id: runner
        Process {
            onExited: { root.refresh(); destroy(); }
        }
    }

    function connect() { if (canConnect) run(["connect"]); }
    function disconnect() { run(["disconnect"]); }
    function toggle() { up || busy || state === "error" ? disconnect() : connect(); }
    function setLocation(country, city) { run(["relay", "set", "location", country].concat(city ? [city] : [])); }
    function setLockdown(on) { run(["lockdown-mode", "set", on ? "on" : "off"]); }
    function setAutoConnect(on) { run(["auto-connect", "set", on ? "on" : "off"]); }
    function setLan(on) { run(["lan", "set", on ? "allow" : "block"]); }
    function openApp() { Quickshell.execDetached(["mullvad-vpn"]); }
    // account page on mullvad.net: log in there to add time (pay)
    function openAccountSite() { Quickshell.execDetached(["xdg-open", "https://mullvad.net/en/account"]); }

    Component.onCompleted: refresh()
}

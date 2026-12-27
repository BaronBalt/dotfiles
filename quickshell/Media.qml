import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "titles.js" as Titles

// Now playing from any MPRIS player, truncated to 37 chars like waybar's max-length.
// Shows the player that most recently started playing, even after it's paused.
// Until something plays: whatever is playing, then Spotify, then anything with a track.
Module {
    id: root
    property var last: null   // player that most recently started playing
    readonly property var player: {
        const ps = Mpris.players.values.filter(p => p.trackTitle !== "");
        const spotify = p => /spotify/i.test(p.identity + p.dbusName);
        return (ps.includes(last) ? last : null)
            ?? ps.find(p => p.isPlaying)
            ?? ps.find(spotify)
            ?? ps[0] ?? null;
    }

    Instantiator {
        model: Mpris.players
        Connections {
            required property MprisPlayer modelData
            target: modelData
            function onIsPlayingChanged() { if (modelData.isPlaying) root.last = modelData; }
        }
    }
    readonly property bool isSpotify: player !== null && /spotify/i.test(player.identity + player.dbusName)
    // video in a browser (Rive, YouTube...) gets a camera; Spotify and other players a note
    readonly property bool isBrowser: player !== null
        && /firefox|zen|chrom|brave|vivaldi|librewolf|epiphany/i.test(player.identity + player.dbusName)
    readonly property string icon: isBrowser && !isSpotify ? "\u{f0567}" : "\u{f075a}"
    readonly property int maxLength: 37

    function clip(s) {
        return s.length > maxLength ? s.slice(0, maxLength - 1) + "…" : s;
    }
    // "Artist - Title", or just the title when there's no artist (most browser media);
    // titles and artists are tidied by the rules in titles.js
    function track(p) {
        const t = Titles.clean(p.trackTitle);
        const a = Titles.artist(p.trackArtist);
        return a ? a + " - " + t : t;
    }

    visible: player !== null
    implicitWidth: visible ? label.implicitWidth + 10 : 0
    text: player ? clip(icon + " " + track(player)) : ""
    tooltip: player ? track(player) + (player.trackAlbum ? " [" + player.trackAlbum + "]" : "") : ""

    // left click opens the media dropdown (Bar.qml); right play/pause, middle next
    onClicked: m => {
        if (!player) return;
        if (m.button === Qt.RightButton && player.canTogglePlaying) player.togglePlaying();
        else if (m.button === Qt.MiddleButton && player.canGoNext) player.next();
    }
}

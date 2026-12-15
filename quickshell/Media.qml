import QtQuick
import Quickshell.Services.Mpris

// Now playing from any MPRIS player, truncated to 37 chars like waybar's max-length.
// Picks, in order: Spotify if playing, anything playing, Spotify, anything with a track.
Module {
    id: root
    readonly property var player: {
        const ps = Mpris.players.values.filter(p => p.trackTitle !== "");
        const spotify = p => /spotify/i.test(p.identity + p.dbusName);
        return ps.find(p => p.isPlaying && spotify(p))
            ?? ps.find(p => p.isPlaying)
            ?? ps.find(spotify)
            ?? ps[0] ?? null;
    }
    readonly property bool isSpotify: player !== null && /spotify/i.test(player.identity + player.dbusName)
    readonly property int maxLength: 37

    function clip(s) {
        return s.length > maxLength ? s.slice(0, maxLength - 1) + "…" : s;
    }
    // "Artist - Title", or just the title when there's no artist (most browser media)
    function track(p) {
        return p.trackArtist ? p.trackArtist + " - " + p.trackTitle : p.trackTitle;
    }

    visible: player !== null
    implicitWidth: visible ? label.implicitWidth + 10 : 0
    text: player ? clip((isSpotify ? " " : "\u{f075a} ") + track(player)) : ""
    tooltip: player ? track(player) + (player.trackAlbum ? " [" + player.trackAlbum + "]" : "") : ""

    // left click opens the media dropdown (Bar.qml); right play/pause, middle next
    onClicked: m => {
        if (!player) return;
        if (m.button === Qt.RightButton && player.canTogglePlaying) player.togglePlaying();
        else if (m.button === Qt.MiddleButton && player.canGoNext) player.next();
    }
}

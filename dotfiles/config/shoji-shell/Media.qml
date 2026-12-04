pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Whatever is playing.
//
// A singleton because the position has to be polled -- MPRIS does not push it
// -- and one poll for the shell is enough however many screens are showing it.
Singleton {
    id: root
    property bool active: false

    // The speaker widget registers itself here. While the speaker plays its own
    // music it takes over from MPRIS (not in pc-audio mode: then the PC player
    // is the one being heard and stays in control).
    property var kolonka: null
    readonly property bool onSpeaker: !!kolonka && !kolonka.live
        && (kolonka.playing || (kolonka.paused && !(hasPlayer && player.isPlaying)))

    readonly property var players: Mpris.players ? Mpris.players.values : []

    // The one that is playing, else the one that could be. Derived rather than
    // remembered, so a player that quits cannot leave the row pointing at it.
    readonly property var player: {
        var playing = null;
        var any = null;
        for (var i = 0; i < players.length; i++) {
            var candidate = players[i];
            if (!any)
                any = candidate;
            if (!playing && candidate.isPlaying)
                playing = candidate;
        }
        return playing || any;
    }

    readonly property bool hasPlayer: player !== null && player !== undefined
    readonly property bool usable: onSpeaker || hasPlayer
    readonly property string title: onSpeaker ? kolonka.title
        : hasPlayer && player.trackTitle ? player.trackTitle : ""
    readonly property string artist: onSpeaker ? kolonka.subtitle
        : hasPlayer && player.trackArtist ? player.trackArtist : ""
    readonly property string art: !onSpeaker && hasPlayer && player.trackArtUrl
        ? player.trackArtUrl : ""
    readonly property bool playing: onSpeaker ? kolonka.playing : hasPlayer && player.isPlaying

    readonly property bool canPrevious: onSpeaker || hasPlayer && player.canGoPrevious
    readonly property bool canNext: onSpeaker || hasPlayer && player.canGoNext
    readonly property bool canToggle: onSpeaker || hasPlayer && player.canTogglePlaying
    // The speaker's player has no seek command.
    readonly property bool canSeek: !onSpeaker && hasPlayer && player.canSeek && length > 0

    // Polled, not pushed. Only while something is actually playing: a paused
    // player's position does not move, and the whole layer repaints when this
    // changes.
    property real position: 0
    readonly property real length: onSpeaker ? kolonka.speaker.total || 0
        : hasPlayer && player.lengthSupported ? player.length : 0
    readonly property real elapsed: onSpeaker ? kolonka.elapsed : position

    Timer {
        running: root.active && !root.onSpeaker && root.playing && root.player.positionSupported
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.position = root.player.position
    }

    onPlayerChanged: position = hasPlayer && player.positionSupported
        ? player.position : 0

    Connections {
        target: root.player
        function onTrackChanged(): void { root.position = root.hasPlayer && root.player.positionSupported ? root.player.position : 0; }
        function onPositionChanged(): void { root.position = root.hasPlayer && root.player.positionSupported ? root.player.position : 0; }
    }

    function toggle() {
        if (onSpeaker)
            kolonka.togglePlay();
        else if (hasPlayer && player.canTogglePlaying)
            player.togglePlaying();
    }

    function next() {
        if (onSpeaker)
            kolonka.act("next");
        else if (hasPlayer && player.canGoNext)
            player.next();
    }

    function previous() {
        if (onSpeaker)
            kolonka.act("prev");
        else if (hasPlayer && player.canGoPrevious)
            player.previous();
    }

    function seekFraction(fraction) {
        if (!canSeek)
            return;
        var target = Math.max(0, Math.min(1, fraction)) * length;
        player.position = target;
        position = target;
    }

    function clock(seconds) {
        if (!(seconds > 0))
            return "0:00";
        var total = Math.floor(seconds);
        var minutes = Math.floor(total / 60);
        var rest = total % 60;
        return minutes + ":" + (rest < 10 ? "0" : "") + rest;
    }
}

import QtQuick
import org.kde.plasma.private.mpris as Mpris

// Picks a player through Plasma's own MPRIS module (the one its Media Player widget uses)
// and keeps a position that can be trusted.
Item {
    id: root

    property bool anyPlayer: false

    property var player: null

    // Set by hand, not with a binding: a player that quits turns into null without telling its bindings.
    function pick() {
        let found = null
        for (let i = 0; i < players.count && !anyPlayer && !found; i++) {
            const p = players.objectAt(i)
            if (p?.isSpotify)
                found = p.container
        }
        found = found ?? mpris.currentPlayer
        if (found === player && found)
            return
        player = found
        playerChanged()
    }

    onAnyPlayerChanged: pick()
    Component.onCompleted: pick()

    readonly property int status: player?.playbackStatus ?? 0
    readonly property bool playing: status === Mpris.PlaybackStatus.Playing
    readonly property bool active: status > Mpris.PlaybackStatus.Stopped && (track !== "" || playing)
    readonly property string track: player?.track ?? ""
    readonly property string artist: player?.artist ?? ""
    readonly property string album: player?.album ?? ""
    readonly property string artUrl: player?.artUrl ?? ""
    readonly property string identity: player?.identity ?? ""
    readonly property real length: (player?.length ?? 0) / 1000        // ms, 0 when unknown
    readonly property real rate: player?.rate || 1
    property real position: 0                                          // ms, moves once a second

    // The last position the player told us, and when it did.
    property real knownPosition: 0
    property real knownAt: 0

    function now(): real {
        if (length <= 0)
            return 0        // Spotify shows a nameless "Up next" with no length while it loads a song
        return Math.min(length, knownPosition + (playing ? (Date.now() - knownAt) * rate : 0))
    }

    function know(ms: real) {
        knownPosition = ms
        knownAt = Date.now()
        tick()
    }

    // Shows the time and wakes up again just after the next whole second.
    function tick() {
        position = now()
        ticker.stop()
        if (playing && length > 0 && position < length) {
            ticker.interval = Math.max(50, (1000 - position % 1000) / rate + 15)
            ticker.start()
        }
    }

    // Spotify's answer can be stale right after a change, so ask now and twice more.
    function recheck() {
        player?.updatePosition()
        soon.restart()
        later.restart()
    }

    function next() { player?.Next() }
    function previous() { player?.Previous() }
    function playPause() { player?.PlayPause() }

    function seek(ms: real) {
        if (!player?.canSeek || length <= 0)
            return
        player.position = Math.round(Math.max(0, Math.min(length, ms)) * 1000)
        know(ms)
        recheck()
    }

    onPlayerChanged: { know((player?.position ?? 0) / 1000); recheck() }
    onTrackChanged: { know(0); recheck() }
    onLengthChanged: { tick(); recheck() }

    // `playing` has already flipped here, so work out the elapsed time by hand.
    onPlayingChanged: {
        if (!playing && knownAt > 0)
            knownPosition += (Date.now() - knownAt) * rate
        knownAt = Date.now()
        tick()
        recheck()
    }

    Timer { id: ticker; onTriggered: root.tick() }
    Timer { id: soon; interval: 400; onTriggered: root.player?.updatePosition() }
    Timer { id: later; interval: 1500; onTriggered: root.player?.updatePosition() }
    Timer {
        interval: 10000; repeat: true; running: root.playing
        onTriggered: root.player?.updatePosition()
    }

    Connections {
        target: root.player
        function onPositionChanged() { root.know(root.player.position / 1000) }
    }

    Mpris.Mpris2Model { id: mpris; onCurrentPlayerChanged: Qt.callLater(root.pick) }

    Instantiator {
        id: players
        model: mpris
        delegate: QtObject {
            required property var container
            required property bool isMultiplexer
            required property string identity
            required property string desktopEntry
            readonly property bool isSpotify: !isMultiplexer && /spotify/i.test(identity + " " + desktopEntry)
        }
        onObjectAdded: Qt.callLater(root.pick)
        onObjectRemoved: Qt.callLater(root.pick)
    }
}

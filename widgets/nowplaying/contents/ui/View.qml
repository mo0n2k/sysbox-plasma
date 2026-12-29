import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "shared" as Sysbox

Item {
    id: view

    required property var player
    property string json                 // the look, see Sysbox.Look
    property bool tall: false
    property real coverScale: 1
    property bool accentFromCover: false
    property bool showCover: true
    property bool showArtist: true
    property bool showAlbum: true
    property bool showBar: true
    property bool showTimes: true
    property int buttonMode: 0           // 0 on hover, 1 always, 2 never

    readonly property bool hovered: hover.hovered
    readonly property real shownPosition: seek.pressed ? seek.place : player.position

    // The least height that fits the title, bar and times. Artist and album show when there is room.
    readonly property real minimumHeight: panel.extraHeight + (tall && showCover ? 60 + theLook.gap : 0) + content.coreHeight

    HoverHandler { id: hover }

    Sysbox.Look {
        id: theLook
        json: view.json
        ownAccent: view.accentFromCover && swatch.status === Image.Ready
        accentSource: coverColors.highlight
    }

    // Colors are read from a small copy, so they don't change with the size of the widget.
    Kirigami.ImageColors { id: coverColors; source: swatch }
    Image {
        id: swatch
        width: 64
        height: 64
        sourceSize: Qt.size(64, 64)
        source: view.accentFromCover ? view.player.artUrl : ""
        asynchronous: true
        visible: false
        onSourceChanged: Qt.callLater(refresh)
        onStatusChanged: refresh()
        function refresh() {
            if (status === Image.Ready)
                coverColors.update()
        }
    }

    Sysbox.Panel {
        id: panel
        anchors.fill: parent
        look: theLook
        title: "now playing"
        picture: view.player.active ? view.player.artUrl : ""
    }

    Item {
        id: room
        x: panel.inner.x
        y: panel.inner.y
        width: panel.inner.width
        height: panel.inner.height

        Sysbox.Label {
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width)
            visible: !view.player.active
            look: theLook
            dim: true
            opacity: 0.8
            text: "nothing playing"
        }

        GridLayout {
            id: content

            readonly property real coverSide: view.showCover ? Math.max(0, Math.floor(view.coverScale * (view.tall
                ? Math.min(room.width, room.height - info.implicitHeight - rowSpacing)
                : Math.min(room.height, room.width * 0.45)))) : 0
            readonly property real coreHeight: title.implicitHeight + (view.showBar ? bar.implicitHeight + theLook.gap * 0.6 : 0)
                + (times.used ? times.implicitHeight : 0) + 4 * info.spacing
            readonly property real spareHeight: view.height - view.minimumHeight
            readonly property bool artistFits: spareHeight >= artist.implicitHeight
            readonly property bool albumFits: spareHeight >= (view.showArtist ? artist.implicitHeight : 0) + album.implicitHeight

            anchors.centerIn: parent
            width: room.width
            height: view.tall ? Math.min(room.height, coverSide + (view.showCover ? rowSpacing : 0) + info.implicitHeight) : room.height
            visible: view.player.active
            opacity: view.player.playing ? 1 : 0.5
            Behavior on opacity { NumberAnimation { duration: theLook.fade } }
            layer.enabled: theLook.bare
            layer.effect: Sysbox.SoftShadow { shadowColor: theLook.lightText ? "black" : "white" }

            flow: view.tall ? GridLayout.TopToBottom : GridLayout.LeftToRight
            rows: view.tall ? 2 : 1
            columns: view.tall ? 1 : 2
            columnSpacing: Math.round(theLook.gap * 1.4)
            rowSpacing: theLook.gap

            Sysbox.Cover {
                look: theLook
                visible: view.showCover
                source: view.player.artUrl
                Layout.preferredWidth: content.coverSide
                Layout.preferredHeight: content.coverSide
                Layout.alignment: Qt.AlignCenter
            }

            ColumnLayout {
                id: info
                readonly property int align: view.tall ? Text.AlignHCenter : Text.AlignLeft

                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                spacing: theLook.rowGap

                Sysbox.ScrollLabel {
                    id: title
                    Layout.fillWidth: true
                    look: theLook
                    text: view.player.track || view.player.identity
                    font.weight: Font.DemiBold
                    scaleFactor: 1.18
                    scrolling: view.hovered
                    cursor: theLook.motion === "cursor"
                    horizontalAlignment: info.align
                }
                Sysbox.Label {
                    id: artist
                    Layout.fillWidth: true
                    look: theLook
                    text: view.player.artist
                    visible: view.showArtist && text !== "" && content.artistFits
                    horizontalAlignment: info.align
                }
                Sysbox.Label {
                    id: album
                    Layout.fillWidth: true
                    look: theLook
                    dim: true
                    text: view.player.album
                    visible: view.showAlbum && text !== "" && content.albumFits
                    scaleFactor: 0.92
                    horizontalAlignment: info.align
                }

                Sysbox.Bar {
                    id: bar
                    Layout.fillWidth: true
                    Layout.topMargin: theLook.gap * 0.6
                    visible: view.showBar
                    glides: !seek.pressed
                    showHead: seek.enabled && (view.hovered || seek.pressed)
                    look: theLook
                    value: view.player.length > 0 ? view.shownPosition / view.player.length : 0

                    // A click jumps there. While dragging, the song only jumps when the mouse lets go.
                    MouseArea {
                        id: seek
                        anchors { fill: parent; topMargin: -8; bottomMargin: -theLook.rowGap }
                        enabled: view.player.length > 0 && (view.player.player?.canSeek ?? false)
                        cursorShape: Qt.PointingHandCursor
                        preventStealing: true
                        Accessible.role: Accessible.Slider
                        Accessible.name: "Position in the song"

                        readonly property real place: Math.max(0, Math.min(1, mouseX / width)) * view.player.length
                        property string track           // a song that ends while dragging isn't skipped into
                        onPressed: {
                            track = view.player.track
                            // Holding the mouse on a widget makes the desktop start editing it. Not here.
                            for (let i = view.parent; i; i = i.parent)
                                if (typeof i.cancelEdit === "function")
                                    i.cancelEdit()
                        }
                        onReleased: if (track === view.player.track) view.player.seek(place)
                    }
                }

                // The buttons sit between the two times, so showing them moves nothing.
                Item {
                    id: times
                    readonly property bool used: view.showTimes || view.buttonMode !== 2

                    Layout.fillWidth: true
                    visible: used
                    implicitHeight: view.buttonMode === 2 ? played.implicitHeight : buttons.implicitHeight

                    Sysbox.Label {
                        id: played
                        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                        visible: view.showTimes
                        look: theLook
                        dim: true
                        text: clock(view.shownPosition)
                        font.features: ({ "tnum": 1 })
                        scaleFactor: 0.87

                        // Milliseconds to 1:24, or 1:02:03 from an hour up.
                        function clock(ms: real): string {
                            const s = Math.max(0, Math.floor(ms / 1000))
                            const two = n => String(n).padStart(2, "0")
                            const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60
                            return h > 0 ? h + ":" + two(m) + ":" + two(s % 60) : m + ":" + two(s % 60)
                        }
                    }
                    Row {
                        id: buttons
                        anchors.centerIn: parent
                        opacity: view.buttonMode === 1 || view.buttonMode === 0 && view.hovered ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: theLook.fade } }

                        Sysbox.IconButton {
                            look: theLook
                            icon: "media-skip-backward"; name: "Previous"
                            enabled: view.player.player?.canGoPrevious ?? false
                            onClicked: view.player.previous()
                        }
                        Sysbox.IconButton {
                            look: theLook
                            icon: view.player.playing ? "media-playback-pause" : "media-playback-start"
                            name: view.player.playing ? "Pause" : "Play"
                            enabled: view.player.player?.canControl ?? false
                            onClicked: view.player.playPause()
                        }
                        Sysbox.IconButton {
                            look: theLook
                            icon: "media-skip-forward"; name: "Next"
                            enabled: view.player.player?.canGoNext ?? false
                            onClicked: view.player.next()
                        }
                    }
                    Sysbox.Label {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        visible: view.showTimes
                        look: theLook
                        dim: true
                        text: view.player.length > 0 ? played.clock(view.player.length) : "-:--"
                        font.features: ({ "tnum": 1 })
                        scaleFactor: 0.87
                    }
                }
            }
        }
    }
}

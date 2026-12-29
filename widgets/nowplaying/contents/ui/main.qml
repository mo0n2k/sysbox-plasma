import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation
    toolTipMainText: root.player.active ? root.player.track : Plasmoid.title
    toolTipSubText: root.player.active ? root.player.artist : ""

    readonly property Player player: Player { anyPlayer: Plasmoid.configuration.playerMode === 1 }

    fullRepresentation: View {
        readonly property var cfg: Plasmoid.configuration

        player: root.player
        json: cfg.look
        tall: cfg.layoutMode === 1
        coverScale: cfg.coverSize / 100
        accentFromCover: cfg.accentFromCover
        showCover: cfg.showCover
        showArtist: cfg.showArtist
        showAlbum: cfg.showAlbum
        showBar: cfg.showBar
        showTimes: cfg.showTimes
        buttonMode: cfg.buttonMode

        Layout.minimumWidth: tall ? 170 : 200
        Layout.minimumHeight: minimumHeight
        Layout.preferredWidth: tall ? 260 : 400
        Layout.preferredHeight: tall ? 390 : 150
    }
}

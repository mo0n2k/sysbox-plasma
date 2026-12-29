import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "stats.js" as Stats

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    fullRepresentation: View {
        id: view

        source: Readings {
            parent: view
            setup: Stats.readSetup(root.cfg.setup)
            drive: root.cfg.drive
            seconds: root.cfg.seconds
            readings: root.cfg.readings
        }
        json: root.cfg.look
        columnCount: root.cfg.columns
        options: ({ readings: root.cfg.readings, fahrenheit: root.cfg.fahrenheit, bits: root.cfg.bits })

        Layout.minimumWidth: 140 * layout.length
        Layout.minimumHeight: 60
        Layout.preferredWidth: 250 * layout.length
        Layout.preferredHeight: wantedHeight
    }
}

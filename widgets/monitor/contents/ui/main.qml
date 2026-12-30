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
            id: readings
            parent: view
            setup: Stats.readSetup(root.cfg.setup)
            drive: root.cfg.drive
            seconds: root.cfg.seconds
            readings: root.cfg.readings
        }
        json: root.cfg.look
        columnCount: root.cfg.columns
        options: ({ readings: root.cfg.readings, fahrenheit: root.cfg.fahrenheit, bits: root.cfg.bits })

        Fit {
            id: fit
            view: view
            settings: root.cfg
            wants: [root.cfg.setup, root.cfg.columns, root.cfg.look].join("\n")
            wantedHeight: view.wantedHeight
            wantedColumns: view.layout.length
            ready: !readings.wantsGpu || readings.gpu !== ""
        }

        Layout.minimumWidth: Math.max(140 * layout.length, fit.least.width)
        Layout.minimumHeight: Math.max(60, fit.least.height)
        Layout.preferredWidth: 250 * layout.length
        Layout.preferredHeight: wantedHeight
    }
}

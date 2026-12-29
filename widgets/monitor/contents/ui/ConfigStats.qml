import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.ksysguard.sensors as Sensors
import "stats.js" as Stats

KCM.SimpleKCM {
    id: page

    property string cfg_setup
    property alias cfg_columns: columns.value
    property alias cfg_readings: readings.value
    property alias cfg_fahrenheit: fahrenheit.checked
    property alias cfg_bits: bits.checked
    property int cfg_seconds
    property string cfg_drive

    readonly property var setup: Stats.readSetup(cfg_setup)

    function change(edit) {
        const next = Stats.readSetup(cfg_setup)
        edit(next)
        cfg_setup = JSON.stringify(next)
    }
    function move(from, to) { change(s => s.splice(to, 0, s.splice(from, 1)[0])) }

    // The list of sensors fills in little by little.
    Sensors.SensorTreeModel {
        id: tree
        onRowsInserted: listing.restart()
    }
    Timer { id: listing; interval: 200; running: true; onTriggered: page.listDrives() }

    function listDrives() {
        const list = [{ id: "all", name: "all drives together" }]
        const id = at => String(tree.data(at, Sensors.SensorTreeModel.SensorId) ?? "")
        for (let i = 0; i < tree.rowCount(); i++) {
            const group = tree.index(i, 0)
            for (let k = 0; k < tree.rowCount(group); k++) {
                const at = tree.index(k, 0, group)
                for (let n = 0; n < tree.rowCount(at); n++) {
                    const found = id(tree.index(n, 0, at)).match(/^disk\/([\w-]+)\/usedPercent$/)
                    if (found && found[1] !== "all")
                        list.push({ id: found[1], name: tree.data(at) })
                }
            }
        }
        for (const d of list.filter((d, i) => list.some((o, k) => k !== i && o.name === d.name)))
            d.about = d.id
        list.forEach(d => { if (d.about) d.name += " (" + d.about.slice(0, 8) + ")"; delete d.about })
        // A drive that isn't connected now stays chosen.
        if (cfg_drive && !list.some(d => d.id === cfg_drive))
            list.push({ id: cfg_drive, name: "a drive that isn't connected" })
        if (JSON.stringify(list) !== JSON.stringify(drive.model))
            drive.model = list
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        Kirigami.FormLayout {
            Layout.fillWidth: true

            QQC2.SpinBox { id: columns; Kirigami.FormData.label: "Columns:"; from: 1; to: 4 }
            QQC2.ComboBox {
                Kirigami.FormData.label: "Update every:"
                readonly property var choices: [1, 2, 5, 10]
                model: ["1 second", "2 seconds", "5 seconds", "10 seconds"]
                currentIndex: choices.indexOf(page.cfg_seconds)
                onActivated: i => page.cfg_seconds = choices[i]
            }
            QQC2.SpinBox {
                id: readings
                Kirigami.FormData.label: "Graph length:"
                from: 20; to: 240; stepSize: 10
                textFromValue: v => v + " updates"
                valueFromText: t => parseInt(t)
            }
            QQC2.ComboBox {
                id: drive
                Kirigami.FormData.label: "Storage:"
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                textRole: "name"
                valueRole: "id"
                model: [{ id: "all", name: "all drives together" }]
                onActivated: page.cfg_drive = currentValue
                onModelChanged: select()
                Component.onCompleted: select()
                Connections { target: page; function onCfg_driveChanged() { drive.select() } }
                function select() { currentIndex = indexOfValue(page.cfg_drive || "all") }
            }
            QQC2.CheckBox { id: fahrenheit; Kirigami.FormData.label: "Units:"; text: "temperature in °F" }
            QQC2.CheckBox { id: bits; text: "network speed in bits" }
        }

        Kirigami.Separator { Layout.fillWidth: true }

        Repeater {
            model: Stats.modules.length      // a fixed number, so that a click doesn't rebuild the page
            ColumnLayout {
                id: entry
                required property int index
                readonly property var stat: page.setup[index]
                readonly property var parts: Stats.module(stat.id).parts

                Layout.fillWidth: true
                spacing: 0

                RowLayout {
                    QQC2.ToolButton {
                        icon.name: "go-up"
                        text: "Move " + entry.stat.id + " up"
                        display: QQC2.AbstractButton.IconOnly
                        enabled: entry.index > 0
                        onClicked: page.move(entry.index, entry.index - 1)
                    }
                    QQC2.ToolButton {
                        icon.name: "go-down"
                        text: "Move " + entry.stat.id + " down"
                        display: QQC2.AbstractButton.IconOnly
                        enabled: entry.index < page.setup.length - 1
                        onClicked: page.move(entry.index, entry.index + 1)
                    }
                    QQC2.CheckBox {
                        text: entry.stat.id
                        font.bold: true
                        checked: entry.stat.on
                        onToggled: {
                            const on = checked
                            page.change(s => s[entry.index].on = on)
                            checked = Qt.binding(() => entry.stat.on)
                        }
                    }
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.leftMargin: Kirigami.Units.gridUnit * 5
                    spacing: Kirigami.Units.largeSpacing
                    visible: entry.stat.on
                    Repeater {
                        model: entry.parts
                        QQC2.CheckBox {
                            required property var modelData
                            text: modelData.id
                            checked: entry.stat.parts.includes(modelData.id)
                            onToggled: {
                                const on = checked, id = modelData.id
                                page.change(s => {
                                    const e = s[entry.index]
                                    e.parts = e.parts.filter(p => p !== id).concat(on ? [id] : [])
                                })
                                checked = Qt.binding(() => entry.stat.parts.includes(id))
                            }
                        }
                    }
                }
            }
        }

        QQC2.Button {
            text: "Back to the usual stats"
            enabled: page.cfg_setup !== ""
            onClicked: page.cfg_setup = ""
        }
    }
}

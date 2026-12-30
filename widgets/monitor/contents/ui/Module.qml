import QtQuick
import "shared" as Sysbox
import "stats.js" as Stats

// One stat: its heading, and its parts below that.
Column {
    id: root

    required property var plan           // { module, parts }
    required property Sysbox.Look look
    required property var source         // Readings, or something like it
    required property var options
    property bool hidesName: false       // the name is already in the panel's outline
    property bool hasCursor: false
    property real extra: 0               // more room, which the graph takes

    readonly property var module: plan.module
    readonly property var value: { source.now; return module.value ? module.value(source.get) : undefined }

    // The height without `extra`. Not from `visible`: that is false for everything while the desktop is hidden.
    readonly property real naturalHeight: {
        let h = 0, n = 0
        for (const c of children)
            if (c !== top && c.implicitHeight > 0 || c === top && top.used) { h += c.implicitHeight; n++ }
        return h + Math.max(0, n - 1) * spacing
    }

    spacing: Math.round(8 * look.v.spacing)

    Item {
        id: top
        readonly property bool used: !root.hidesName || root.module.value !== undefined
        width: parent.width
        implicitHeight: heading.implicitHeight
        visible: used

        Sysbox.Label {
            id: heading
            look: root.look
            visible: !root.hidesName
            text: root.module.id
            color: root.look.accent
            font.weight: Font.Medium
            scaleFactor: 1.18
        }
        Sysbox.Cursor {
            look: root.look
            visible: root.hasCursor && heading.visible
            size: heading.font.pixelSize
            anchors.verticalCenter: heading.verticalCenter
            x: heading.implicitWidth + 5
        }
        Sysbox.Label {
            anchors.right: parent.right
            look: root.look
            visible: root.module.value !== undefined
            text: Stats.percent(root.value)
            font.weight: Font.Medium
            font.features: ({ "tnum": 1 })
            scaleFactor: 1.18
        }
    }

    Repeater {
        model: root.plan.parts
        Loader {
            id: part
            required property var modelData
            width: root.width
            height: implicitHeight + (modelData.kind === "graph" ? root.extra : 0)
            sourceComponent: ({ bar: barPart, graph: graphPart, cores: coresPart, processes: processPart })[modelData.kind] ?? rowPart

            Component {
                id: barPart
                Sysbox.Bar { look: root.look; value: (root.value ?? 0) / 100; warns: root.module.warns ?? false }
            }
            Component {
                id: graphPart
                Sysbox.Graph {
                    look: root.look
                    values: root.source.history[root.module.id] ?? []
                    readings: root.options.readings
                    leastTop: part.modelData.leastTop ?? 0
                }
            }
            Component {
                id: rowPart
                StatRow {
                    look: root.look
                    name: part.modelData.id
                    value: { root.source.now; return part.modelData.text(root.source.get, root.options) }
                }
            }
            Component {
                id: coresPart
                Row {
                    id: coreRow
                    readonly property int count: root.source.cores
                    readonly property int tall: Math.round(root.look.fontSize * 1.2)
                    height: tall
                    spacing: 3
                    Repeater {
                        model: coreRow.count
                        Rectangle {
                            required property int index
                            readonly property real part: { root.source.now; return Math.min(1, (root.source.get("cpu/cpu" + index + "/usage") ?? 0) / 100) }
                            width: (coreRow.width - (coreRow.count - 1) * coreRow.spacing) / coreRow.count
                            height: coreRow.tall
                            color: root.look.track
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: Math.round(parent.height * parent.part)
                                color: root.look.v.redZone && parent.part > 0.8 ? root.look.warning : root.look.bar
                            }
                        }
                    }
                }
            }
            Component {
                id: processPart
                Column {
                    spacing: root.spacing
                    StatRow { look: root.look; width: parent.width; name: part.modelData.id }
                    Processes {
                        id: list
                        width: parent.width
                        spacing: root.spacing
                        look: root.look
                        cores: root.source.cores
                        attribute: part.modelData.attribute
                        Connections { target: root.source; function onUpdated() { list.read() } }
                    }
                }
            }
        }
    }
}

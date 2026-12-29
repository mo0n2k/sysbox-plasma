import QtQuick
import "shared" as Sysbox
import "stats.js" as Stats

Item {
    id: view

    required property var source         // Readings
    property string json                 // the look, see Sysbox.Look
    property int columnCount: 1
    property var options: ({ readings: 60, fahrenheit: false, bits: false })

    readonly property var plan: source.plan
    readonly property var layout: Stats.columns(plan, columnCount)
    readonly property bool single: plan.length === 1

    // The height that fits everything at this width
    readonly property real wantedHeight: Math.ceil(panel.extraHeight + content.naturalHeight)

    Sysbox.Look { id: theLook; json: view.json }

    Sysbox.Panel {
        id: panel
        anchors.fill: parent
        look: theLook
        title: view.single ? view.plan[0].module.id : "sysbox"
    }

    Item {
        id: room
        x: panel.inner.x
        y: panel.inner.y
        width: panel.inner.width
        height: panel.inner.height

        // Too little height shrinks everything instead of cutting it off.
        readonly property real fit: Math.min(1, content.naturalHeight > 0 ? height / content.naturalHeight : 1)

        Row {
            id: content
            readonly property int gap: Math.round(28 * theLook.v.spacing)
            readonly property real naturalHeight: { let h = 0; for (const c of children) h = Math.max(h, c.naturalHeight ?? 0); return h }

            width: room.width / Math.max(0.1, room.fit)
            transformOrigin: Item.TopLeft
            scale: room.fit
            spacing: gap
            layer.enabled: theLook.bare
            layer.effect: Sysbox.SoftShadow { shadowColor: theLook.lightText ? "black" : "white" }

            Repeater {
                model: view.layout
                Column {
                    id: column
                    required property var modelData
                    required property int index
                    readonly property int graphs: modelData.filter(p => p.parts.some(q => q.kind === "graph")).length
                    readonly property real spare: Math.max(0, room.height / room.fit - naturalHeight)
                    readonly property real naturalHeight: { let h = 0; for (const c of children) h += c.naturalHeight ?? 0; return h }

                    width: (content.width - (view.layout.length - 1) * content.gap) / view.layout.length
                    spacing: 0

                    Repeater {
                        model: column.modelData
                        Item {
                            id: slot
                            required property var modelData
                            required property int index
                            readonly property bool grows: modelData.parts.some(q => q.kind === "graph")
                            readonly property real between: index === 0 ? 0 : Math.round(24 * theLook.v.spacing)
                            readonly property real naturalHeight: between + stat.naturalHeight

                            width: column.width
                            height: between + stat.implicitHeight

                            Sysbox.Divider {
                                look: theLook
                                visible: slot.index > 0 && theLook.v.separator !== "none"
                                width: parent.width
                                y: Math.round(slot.between / 2)
                            }
                            Module {
                                id: stat
                                y: slot.between
                                width: parent.width
                                plan: slot.modelData
                                look: theLook
                                source: view.source
                                options: view.options
                                extra: slot.grows ? Math.min(160, Math.floor(column.spare / column.graphs)) : 0
                                hidesName: view.single && theLook.hasTitle
                                hasCursor: theLook.motion === "cursor" && column.index === 0 && slot.index === 0
                            }
                        }
                    }
                }
            }
        }

        Sysbox.Label {
            anchors.centerIn: parent
            visible: view.plan.length === 0
            look: theLook
            dim: true
            text: "nothing to show"
        }
    }
}

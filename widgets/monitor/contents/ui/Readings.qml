import QtQuick
import org.kde.ksysguard.sensors as Sensors
import "stats.js" as Stats

// Reads the sensors through Plasma's own ksystemstats service. All readings are handed on
// together, once per interval, so the widget is drawn once and not for every number.
Item {
    id: root

    property var setup: []
    property string drive: "all"       // or the id of one
    property int seconds: 2
    property int readings: 60

    readonly property var has: ({ gpu: gpu !== "", battery: battery.item?.present ?? false })
    readonly property var plan: Stats.plan(setup, has)

    property var now: ({})              // sensor id to value
    property var history: ({})          // "module/part" to a list of values
    signal updated

    function get(id: string): var {
        return id.startsWith("battery/") ? battery.item?.values[id] : now[resolve(id)]
    }

    function resolve(id: string): string {
        return id.replace("GPU", gpu).replace("DISK", "disk/" + (drive || "all"))
    }

    // The first graphics card that reports anything. Integrated ones are often gpu1.
    property string gpu: ""
    readonly property bool wantsGpu: setup.some(s => s.on && (s.id === "gpu" || s.id === "power" || s.id === "temperature" && s.parts.includes("gpu")))
    Instantiator {
        model: root.wantsGpu && root.gpu === "" ? 4 : 0
        delegate: Sensors.Sensor {
            required property int index
            sensorId: "gpu/gpu" + index + "/usage"
            onStatusChanged: if (status === Sensors.Sensor.Ready && root.gpu === "") Qt.callLater(() => { if (root.gpu === "") root.gpu = "gpu/gpu" + index })
        }
    }

    Loader {
        id: battery
        active: root.setup.some(s => s.id === "battery" && s.on)
        source: "Battery.qml"
    }

    readonly property int cores: now["cpu/all/coreCount"] ?? 0
    readonly property string wanted: Stats.sensorsFor(plan, resolve, cores).join("\n")      // text, so that it only changes when it differs
    Instantiator {
        id: sensors
        model: root.wanted === "" ? [] : root.wanted.split("\n")
        delegate: Sensors.Sensor {
            required property string modelData
            sensorId: modelData
            updateRateLimit: root.seconds * 1000
        }
    }

    function read() {
        const values = {}
        for (let i = 0; i < sensors.count; i++) {
            const s = sensors.objectAt(i)
            if (s && s.status === Sensors.Sensor.Ready && s.value !== undefined)
                values[s.sensorId] = s.value
        }
        now = values
        const lists = {}
        for (const p of plan)
            for (const part of p.parts)
                if (part.kind === "graph") {
                    const v = (part.value ?? p.module.value)(get), key = p.module.id
                    lists[key] = (history[key] ?? []).concat([typeof v === "number" ? (part.value ? v : v / 100) : undefined]).slice(-readings)
                }
        history = lists
        updated()
    }

    Timer { interval: root.seconds * 1000; repeat: true; running: root.visible; onTriggered: root.read() }
    // The first readings, without waiting a whole interval
    Timer { interval: 700; running: true; onTriggered: root.read() }
    onWantedChanged: soon.restart()
    Timer { id: soon; interval: 700; onTriggered: root.read() }
}

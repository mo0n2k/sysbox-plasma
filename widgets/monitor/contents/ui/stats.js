.pragma library

// Every stat the monitor can show. A sensor is only read while something that needs it is showing.
// `get(sensor)` gives a reading or undefined, and `o` holds the units. GPU and DISK stand for the graphics
// card that was found and the drive that was chosen.

const missing = "n/a"
const number = v => typeof v === "number" && isFinite(v)
const fixed = (v, digits, unit) => number(v) ? v.toFixed(digits) + unit : missing

function percent(v) { return number(v) ? Math.round(Math.max(0, Math.min(100, v))) + "%" : missing }
function gigabytes(v) { return number(v) ? (v / 1073741824).toFixed(1) + " GB" : missing }
function clock(mhz) { return number(mhz) && mhz > 0 ? (mhz / 1000).toFixed(2) + " GHz" : missing }
function temperature(c, o) {
    return !number(c) || c <= 0 ? missing : o.fahrenheit ? Math.round(c * 9 / 5 + 32) + "°F" : Math.round(c) + "°C"
}
function scaled(v, units) {
    if (!number(v) || v < 0)
        return missing
    let i = 0
    while (v >= (i === 0 ? 999.5 : 999.95) && i < units.length - 1) { v /= 1000; i++ }
    return v.toFixed(i === 0 ? 0 : 1) + " " + units[i]
}
function bytes(v) { return scaled(v, ["B", "KB", "MB", "GB", "TB"]) }
function speed(v, o) {
    return o.bits ? scaled(v * 8, ["bit/s", "kbit/s", "Mbit/s", "Gbit/s"]) : scaled(v, ["B/s", "KB/s", "MB/s", "GB/s"])
}
function uptime(s) {
    if (!number(s))
        return missing
    const m = Math.floor(s / 60), d = Math.floor(m / 1440), h = Math.floor(m / 60) % 24
    return (d > 0 ? d + "d " : "") + h + "h " + m % 60 + "m"
}
function sum(a, b) { return number(a) && number(b) ? a + b : undefined }

const row = (id, sensor, text, more) => Object.assign({ id, kind: "row", sensors: [sensor], text: (get, o) => text(get(sensor), o) }, more)
const bar = { id: "bar", kind: "bar", sensors: [] }
const graph = { id: "graph", kind: "graph", sensors: [] }
const hidden = { off: true }

const modules = [
    { id: "cpu", sensors: ["cpu/all/usage"], value: get => get("cpu/all/usage"), warns: true, parts: [
        bar, graph,
        { id: "cores", kind: "cores", sensors: ["cpu/all/coreCount"], off: true },
        row("clock", "cpu/all/averageFrequency", clock),
        { id: "load", kind: "row", off: true,
          sensors: ["cpu/loadaverages/loadaverage1", "cpu/loadaverages/loadaverage5", "cpu/loadaverages/loadaverage15"],
          text: get => [1, 5, 15].map(n => fixed(get("cpu/loadaverages/loadaverage" + n), 2, "")).join("  ") }
    ] },
    { id: "gpu", sensors: ["GPU/usage"], value: get => get("GPU/usage"), warns: true, needs: "gpu", parts: [
        bar, Object.assign({}, graph, hidden),
        row("clock", "GPU/coreFrequency", clock),
        row("memory", "GPU/usedVram", gigabytes)
    ] },
    { id: "ram", sensors: ["memory/physical/usedPercent"], value: get => get("memory/physical/usedPercent"), warns: true, parts: [
        bar, Object.assign({}, graph, hidden),
        row("used", "memory/physical/used", gigabytes),
        row("total", "memory/physical/total", gigabytes),
        row("swap", "memory/swap/used", gigabytes, hidden)
    ] },
    { id: "temperature", sensors: [], parts: [
        row("cpu", "cpu/all/averageTemperature", temperature),
        row("gpu", "GPU/temperature", temperature, { needs: "gpu" })
    ] },
    { id: "network", sensors: [], parts: [
        { id: "graph", kind: "graph", leastTop: 100000, sensors: ["network/all/download", "network/all/upload"],
          value: get => sum(get("network/all/download"), get("network/all/upload")) },
        row("download", "network/all/download", speed),
        row("upload", "network/all/upload", speed),
        row("total down", "network/all/totalDownload", bytes, hidden),
        row("total up", "network/all/totalUpload", bytes, hidden)
    ] },
    { id: "storage", sensors: ["DISK/usedPercent"], value: get => get("DISK/usedPercent"), warns: true, parts: [
        bar,
        row("used", "DISK/used", bytes, hidden),
        row("free", "DISK/free", bytes),
        row("read", "DISK/read", speed),
        row("write", "DISK/write", speed)
    ] },
    { id: "battery", sensors: [], needs: "battery", value: get => get("battery/percent"), parts: [
        bar,
        { id: "state", kind: "row", sensors: [], text: get => get("battery/state") ?? missing }
    ] },
    { id: "power", off: true, needs: "gpu", sensors: [], parts: [
        { id: "graph", kind: "graph", leastTop: 50, sensors: ["GPU/power"], value: get => get("GPU/power") },
        row("graphics card", "GPU/power", v => fixed(v, 1, " W"))
    ] },
    { id: "system", off: true, sensors: [], parts: [
        { id: "date", kind: "row", sensors: [], text: () => new Date().toLocaleDateString(Qt.locale(), "ddd d MMM") },
        { id: "time", kind: "row", sensors: [], text: () => new Date().toLocaleTimeString(Qt.locale(), Qt.locale().timeFormat(1)) },
        row("uptime", "os/system/uptime", uptime),
        row("system", "os/system/name", v => v ?? missing),
        row("kernel", "os/kernel/version", v => v ?? missing, hidden)
    ] },
    { id: "processes", off: true, sensors: [], parts: [
        { id: "by cpu", kind: "processes", sensors: ["cpu/all/coreCount"], attribute: "usage" },
        { id: "by ram", kind: "processes", sensors: [], attribute: "memory", off: true }
    ] }
]

function module(id) { return modules.find(m => m.id === id) }

// The setting as a list of { id, on, parts }, complete and in order whatever the text holds.
function readSetup(text) {
    let list = []
    try { list = JSON.parse(text) } catch (e) {}
    if (!Array.isArray(list))
        list = []
    const result = []
    const add = entry => {
        const m = module(entry?.id)
        if (!m || result.some(r => r.id === m.id))
            return
        result.push({
            id: m.id, on: typeof entry.on === "boolean" ? entry.on : !m.off,
            parts: Array.isArray(entry.parts) ? m.parts.filter(p => entry.parts.includes(p.id)).map(p => p.id)
                : m.parts.filter(p => !p.off).map(p => p.id)
        })
    }
    list.forEach(add)
    modules.forEach(m => add({ id: m.id }))
    return result
}

// What to draw: modules with their parts, leaving out what this computer doesn't have.
function plan(setup, has) {
    return setup.filter(s => s.on).map(s => {
        const m = module(s.id)
        if (m.needs && !has[m.needs])
            return null
        const parts = m.parts.filter(p => s.parts.includes(p.id) && (!p.needs || has[p.needs]))
        return m.value || parts.length > 0 ? { module: m, parts: parts } : null
    }).filter(p => p !== null)
}

function sensorsFor(plan, resolve, cores) {
    const wanted = new Set()
    for (const p of plan) {
        p.module.sensors.forEach(s => wanted.add(s))
        for (const part of p.parts) {
            part.sensors.forEach(s => wanted.add(s))
            if (part.kind === "cores")
                for (let i = 0; i < cores; i++)
                    wanted.add("cpu/cpu" + i + "/usage")
        }
    }
    return [...wanted].map(resolve).sort()
}

// Splits the modules over columns, in order, so that the tallest column is as short as possible.
function columns(plan, count) {
    const height = p => 3 + p.parts.reduce((h, part) => h + ({ bar: 0.6, graph: 2, processes: 4 }[part.kind] ?? 1), 0)
    const heights = plan.map(height)
    const fits = limit => {
        const result = [[]]
        let used = 0
        plan.forEach((p, i) => {
            if (used > 0 && used + heights[i] > limit) { result.push([]); used = 0 }
            result[result.length - 1].push(p)
            used += heights[i]
        })
        return result
    }
    for (let limit = Math.max(0, ...heights); ; limit += 0.5) {
        const result = fits(limit)
        if (result.length <= count)
            return result
    }
}

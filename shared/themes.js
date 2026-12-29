.pragma library

// Themes, with the same names and values as in the sysbox Mac app, so its theme files work here too.

const standard = {
    background: "see-through", opacity: 0.82, backgroundColor: "#0A0B0E",
    cornerRadius: 10, corners: "rounded", tornEdge: false, shadow: false, glow: 0,
    border: 0.08, borderWidth: 1, borderColor: null, borderDashed: false,
    borderGap: false, borderTitle: false, borderGapPlace: "left", borderGapSize: 1,
    accentColor: "#9ED1FA", textColor: "#FFFFFF", font: "monospaced", textSize: 11, spacing: 1,
    bars: "smooth", barSize: 1, barColor: null, redZone: false, graph: "line",
    leaders: false, separator: "none", backdrop: "none", motion: "automatic", animate: false
}

const choices = {
    background: ["solid", "see-through", "frosted", "cover", "none"],
    corners: ["rounded", "pixel"],
    borderGapPlace: ["left", "center", "right"],
    font: ["monospaced", "standard", "rounded", "serif"],
    bars: ["smooth", "segments", "blocks"],
    graph: ["line", "columns", "blocks"],
    separator: ["none", "line", "dashed"],
    backdrop: ["none", "aurora"],
    motion: ["automatic", "still", "glow", "gap", "cursor", "sweep", "drift"]
}

const limits = {
    opacity: [0.1, 1], cornerRadius: [0, 32], border: [0, 1], borderWidth: [0.5, 4], borderGapSize: [0.5, 4],
    textSize: [9, 18], spacing: [0.5, 1.6], barSize: [1, 4], glow: [0, 1]
}

const builtIn = [
    { name: "sysbox" },
    // The Mac app blurs what is behind this one. A Plasma widget can't, so it is a clear pane here.
    { name: "glass", background: "frosted", opacity: 0.35, backgroundColor: "#0F121A", cornerRadius: 18, border: 0.16,
      accentColor: "#B8E0FF", font: "standard" },
    { name: "paper", background: "solid", opacity: 1, backgroundColor: "#F5F2EB", cornerRadius: 6, border: 0.12,
      accentColor: "#215C9E", textColor: "#14141A", font: "serif" },
    { name: "terminal", background: "solid", opacity: 1, backgroundColor: "#030A05", cornerRadius: 0, border: 0.25,
      accentColor: "#4DF273", textColor: "#B8F5C2" },
    { name: "ember", opacity: 0.88, backgroundColor: "#170D0A", cornerRadius: 14, accentColor: "#FF9E5C",
      textColor: "#FFF2E6", font: "rounded" },
    { name: "bare", background: "none", border: 0, accentColor: "#FFFFFF" },
    { name: "outline", background: "none", cornerRadius: 8, border: 0.9, borderGap: true, borderTitle: true,
      accentColor: "#D6EBFF" },
    { name: "blueprint", opacity: 0.92, backgroundColor: "#0A2B66", cornerRadius: 3, border: 0.4,
      accentColor: "#8FD1FF", textColor: "#DEF0FF" },
    { name: "receipt", background: "solid", opacity: 1, backgroundColor: "#FAF7F0", cornerRadius: 0, border: 0.14,
      tornEdge: true, accentColor: "#1A1A1C", textColor: "#1A1A1C", leaders: true, separator: "dashed" },
    { name: "gauge", background: "solid", opacity: 1, backgroundColor: "#050505", cornerRadius: 5, border: 0.3,
      borderWidth: 1.5, borderColor: "#FFB01A", accentColor: "#FFB01A", textColor: "#FFE6B3", bars: "segments",
      barSize: 2.6, redZone: true, graph: "columns", separator: "line" },
    { name: "neon", opacity: 0.7, backgroundColor: "#0D051A", cornerRadius: 16, border: 1, borderWidth: 2,
      borderColor: "#FF40AD", glow: 0.9, accentColor: "#FF80CC", font: "rounded", barColor: "#33EDFF" },
    { name: "pixel", background: "solid", opacity: 1, backgroundColor: "#291F54", cornerRadius: 12, border: 1,
      borderWidth: 3, borderColor: "#FFF2E8", corners: "pixel", shadow: true, accentColor: "#FFD140",
      textColor: "#FFF2E8", bars: "blocks", barSize: 2.7, graph: "blocks", barColor: "#4DE09E" },
    { name: "aurora", background: "solid", opacity: 1, backgroundColor: "#040916", cornerRadius: 16, border: 0.22,
      borderColor: "#99F2D9", accentColor: "#4DFFAD", textColor: "#F2FAFF", font: "rounded", barColor: "#AD75FF",
      backdrop: "aurora", animate: true }
]

// Whatever is missing, damaged or unknown gets its default, and numbers are brought into their range.
function clean(values) {
    const isColor = v => typeof v === "string" && /^#[0-9a-f]{6}$/i.test(v)
    const result = {}
    for (const key in standard) {
        const usual = standard[key], v = values ? values[key] : undefined
        let ok
        if (key in limits)
            ok = typeof v === "number" && isFinite(v)
        else if (key in choices)
            ok = choices[key].includes(v)
        else if (/Color$/.test(key))
            ok = isColor(v) || (v === null && usual === null)
        else
            ok = typeof v === "boolean"
        result[key] = !ok ? usual : key in limits ? Math.min(Math.max(v, limits[key][0]), limits[key][1]) : v
    }
    return result
}

// Any text, such as a saved setting. Never fails.
function read(text) {
    try { return clean(JSON.parse(text)) } catch (e) { return clean({}) }
}

// Text someone pasted. Null if it isn't a theme.
function parseShared(text) {
    if (text.length > 64 * 1024)
        return null
    try {
        const v = JSON.parse(text)
        if (v === null || typeof v !== "object" || !(v.sysboxTheme >= 1))
            return null
        const name = typeof v.name === "string" ? v.name.replace(/[\x00-\x1f\x7f]/g, "").trim().slice(0, 40) : ""
        return { name: name || "imported", look: clean(v) }
    } catch (e) { return null }
}

function share(name, look) {
    const v = { sysboxTheme: 1, name: name || "my theme" }
    for (const key in look)
        if (look[key] !== null)
            v[key] = look[key]
    return JSON.stringify(v, null, 2)
}

// The outline of a panel as an SVG path, clockwise. With a gap it stays open there, at the top.
function panelPath(x0, y0, x1, y1, radius, corners, torn, gapStart, gapEnd) {
    const tooth = 6
    const pixel = corners === "pixel"
    const r = Math.max(0, Math.min(radius, (x1 - x0) / 2, (y1 - y0) / 2))
    const s = Math.min(Math.round(r / 3), r / 2)
    const c = pixel ? 2 * s : r
    const open = gapEnd > gapStart
    const p = []
    const line = (x, y) => p.push("L" + x.toFixed(2) + " " + y.toFixed(2))
    const arc = (x, y) => { if (r > 0) p.push("A" + r + " " + r + " 0 0 1 " + x.toFixed(2) + " " + y.toFixed(2)) }

    p.push("M" + (open ? gapEnd : x0 + c).toFixed(2) + " " + y0.toFixed(2))
    line(x1 - c, y0)
    if (pixel) { line(x1 - c, y0 + s); line(x1 - s, y0 + s); line(x1 - s, y0 + c); line(x1, y0 + c) } else arc(x1, y0 + r)
    if (torn) {
        const count = Math.max(1, Math.round((x1 - x0) / 9)), w = (x1 - x0) / count
        line(x1, y1 - tooth)
        for (let i = 0; i < count; i++) { line(x1 - (i + 0.5) * w, y1); line(x1 - (i + 1) * w, y1 - tooth) }
    } else {
        line(x1, y1 - c)
        if (pixel) { line(x1 - s, y1 - c); line(x1 - s, y1 - s); line(x1 - c, y1 - s); line(x1 - c, y1) } else arc(x1 - r, y1)
        line(x0 + c, y1)
        if (pixel) { line(x0 + c, y1 - s); line(x0 + s, y1 - s); line(x0 + s, y1 - c); line(x0, y1 - c) } else arc(x0, y1 - r)
    }
    line(x0, y0 + c)
    if (pixel) { line(x0 + s, y0 + c); line(x0 + s, y0 + s); line(x0 + c, y0 + s); line(x0 + c, y0) } else arc(x0 + r, y0)
    if (open) line(gapStart, y0); else p.push("Z")
    return p.join(" ")
}

// How bright an aurora curtain is at a place, from 0 to 1.
function auroraLight(x, y, curtain) {
    const phase = curtain * 2.1
    const edge = 0.5 + 0.13 * Math.sin(x * 8.2 + phase) + 0.05 * Math.sin(x * 19 + phase * 2) + curtain * 0.14
    const above = edge - y
    const fade = above > 0 ? Math.exp(-above / 0.3) : Math.exp(above / 0.06)
    const rays = 0.78 + 0.22 * Math.sin(x * 47 + 3 * Math.sin(x * 9 + phase))
    return fade * rays * Math.pow(Math.max(0, Math.sin(Math.PI * x)), 0.7) * Math.min(y / 0.08, 1)
}

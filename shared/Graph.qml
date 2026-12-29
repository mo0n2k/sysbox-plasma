import QtQuick

// A history from 0 to 1, newest on the right, in the look's style. Undefined values leave a gap.
Canvas {
    id: root

    required property Look look
    property var values: []
    property int readings: 60           // how many fit
    property real leastTop: 0           // above 0: the top is the highest value, but at least this

    implicitHeight: Math.round(28 * look.v.textSize / 11)

    readonly property var style: [look.v.graph, look.bar, readings]
    onValuesChanged: requestPaint()
    onStyleChanged: requestPaint()

    onPaint: {
        const c = getContext("2d"), w = width, h = height
        c.reset()
        const list = values.slice(-readings)
        const known = list.filter(v => v !== undefined)
        const top = leastTop > 0 ? Math.max(leastTop, ...known) : 1
        const at = v => Math.max(0, Math.min(1, v / top))
        c.fillStyle = look.bar

        if (look.v.graph !== "line") {
            const blocky = look.v.graph === "blocks"
            const step = w / readings, block = h / Math.max(1, Math.round(h / 4))
            list.forEach((v, i) => {
                if (v === undefined)
                    return
                // At least a thin line, to tell a zero from a gap.
                const tall = blocky ? Math.max(Math.round(h * at(v) / block), 0.25) * block : Math.max(h * at(v), 1)
                c.fillRect(w - (list.length - i) * step, h - tall, blocky ? step + 0.25 : Math.max(step * 0.55, 1), tall)
            })
            return
        }

        const step = w / Math.max(1, readings - 1), start = w - (list.length - 1) * step
        const y = v => 0.5 + (h - 1) * (1 - at(v))
        c.strokeStyle = look.bar
        c.lineWidth = 1
        for (let i = 0; i < list.length; i++) {
            if (list[i] === undefined)
                continue
            let end = i
            while (end + 1 < list.length && list[end + 1] !== undefined)
                end++
            const trace = () => { for (let k = i; k <= end; k++) c.lineTo(start + k * step, y(list[k])) }
            c.beginPath(); c.moveTo(start + i * step, h); trace(); c.lineTo(start + end * step, h); c.closePath()
            c.globalAlpha = 0.14; c.fill()
            c.beginPath(); c.moveTo(start + i * step, y(list[i])); trace()
            c.globalAlpha = 0.85; c.stroke()
            i = end
        }
    }
}

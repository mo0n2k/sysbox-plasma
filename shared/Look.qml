import QtQuick
import org.kde.kirigami as Kirigami
import "themes.js" as Themes

// How a widget looks: a theme, or the user's own mix. `json` is the widget's "look" setting.
QtObject {
    id: look

    property string json
    readonly property var v: Themes.read(json)

    // A color to use instead of the theme's accent, such as one from a picture.
    property bool ownAccent: false
    property color accentSource

    function alpha(c: color, a: real): color { return Qt.rgba(c.r, c.g, c.b, a) }
    function luminance(c: color): real {
        const f = x => x <= 0.04045 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4)
        return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b)
    }

    // Colors
    readonly property color baseText: v.textColor
    readonly property bool lightText: luminance(baseText) > 0.4
    readonly property bool bare: v.background === "none" || (v.background === "see-through" || v.background === "frosted") && v.opacity < 0.5
    readonly property color text: alpha(baseText, bare ? 1 : 0.9)
    readonly property color dim: alpha(baseText, bare ? 0.88 : 0.6)
    readonly property color track: alpha(baseText, bare ? 0.35 : 0.12)
    readonly property color edge: lightText ? "#73000000" : "#73FFFFFF"      // around text straight on the wallpaper
    readonly property color accent: ownAccent ? readable(accentSource) : v.accentColor
    readonly property color bar: ownAccent ? accent : (v.barColor ?? v.accentColor)
    readonly property color warning: "#FF3D29"
    readonly property color line: alpha(v.borderColor ?? v.textColor, v.border)

    // Any color, made to stand out from the background.
    function readable(c: color): color {
        const s = c.hslSaturation < 0.12 ? 0 : Math.max(c.hslSaturation, 0.45)
        const l = lightText ? Math.min(0.78, Math.max(c.hslLightness, s === 0 ? 0.78 : 0.62)) : Math.min(c.hslLightness, 0.38)
        return Qt.hsla(Math.max(0, c.hslHue), s, l, 1)
    }

    // Sizes
    readonly property int fontSize: Math.round(v.textSize * 13 / 11)
    readonly property int padding: Math.round(14 * v.spacing)
    readonly property int gap: Math.round(10 * v.spacing)
    readonly property int rowGap: Math.round(2 * v.spacing)
    readonly property int barHeight: Math.max(2, Math.round(3.5 * v.textSize / 11 * v.barSize))
    readonly property int pictureRadius: v.corners === "pixel" ? 0 : Math.min(12, Math.round(v.cornerRadius * 0.7))
    readonly property int fade: Kirigami.Units.longDuration > 0 ? 180 : 0

    readonly property string family: {
        switch (v.font) {
        case "monospaced": return "monospace"
        case "serif": return "serif"
        case "rounded": {
            const have = Qt.fontFamilies()
            for (const f of ["Nunito", "Quicksand", "Varela Round", "M PLUS Rounded 1c", "Comfortaa"])
                if (have.includes(f))
                    return f
        }
        }
        return Qt.application.font.family
    }

    // Motion
    readonly property bool hasGap: v.borderGap && v.border > 0
    readonly property bool hasTitle: hasGap && v.borderTitle
    function allows(motion: string): bool {
        switch (motion) {
        case "glow": return v.glow > 0 && v.border > 0 && !v.shadow
        case "gap": return v.border > 0 && v.glow === 0
        case "sweep": return v.bars !== "smooth"
        case "drift": return v.backdrop !== "none" && v.background !== "none"
        }
        return true
    }
    // Follows the switch for animations in the system settings.
    readonly property string motion: {
        if (!v.animate || Kirigami.Units.longDuration === 0)
            return "still"
        if (v.motion !== "automatic")
            return allows(v.motion) ? v.motion : "still"
        if (allows("drift")) return "drift"
        if (allows("glow")) return "glow"
        if (hasGap && allows("gap")) return "gap"
        if (v.bars === "segments") return "sweep"
        const terminal = v.font === "monospaced" && v.cornerRadius === 0 && v.corners === "rounded" && !v.tornEdge
        return v.bars === "blocks" || terminal ? "cursor" : "still"
    }
}

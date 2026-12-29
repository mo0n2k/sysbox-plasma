import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "themes.js" as Themes

// The background and outline of a widget. Put the content inside `inner`.
Item {
    id: root

    required property Look look
    property string title               // shown in the outline, for looks that have it there
    property url picture               // for the "cover" background

    // The room for content, inside the outline and its title.
    readonly property rect inner: Qt.rect(
        box.x0 + look.padding, box.y0 + look.padding + (look.hasTitle ? titleInset * 0.5 : 0),
        Math.max(0, box.x1 - box.x0 - 2 * look.padding),
        Math.max(0, box.y1 - box.y0 - 2 * look.padding - (look.hasTitle ? titleInset * 0.5 : 0) - (look.v.tornEdge ? 6 : 0)))
    // How much the panel takes away from the widget's height.
    readonly property real extraHeight: 2 * look.padding + box.y0 + box.halo + box.drop + (look.hasTitle ? titleInset * 0.5 : 0) + (look.v.tornEdge ? 6 : 0)

    readonly property real titleInset: look.hasTitle ? Math.ceil(name.implicitHeight / 2) : 0
    readonly property bool filled: look.v.background !== "none"
    readonly property real clock: motionClock.seconds

    QtObject {
        id: box
        // Glow and hard shadow need some room inside the widget.
        readonly property real halo: root.look.v.glow > 0 && root.look.v.border > 0 ? 7 : 0
        readonly property real drop: root.look.v.shadow && root.filled ? 5 : 0
        readonly property real x0: halo
        readonly property real y0: Math.max(halo, root.titleInset)
        readonly property real x1: root.width - halo - drop
        readonly property real y1: root.height - halo - drop
        readonly property real half: root.look.v.borderWidth / 2

        readonly property real edge: Math.max(root.look.v.cornerRadius, root.look.padding - 6)
        readonly property real gapLength: Math.min(Math.max(0, x1 - x0 - 2 * edge),
            root.look.hasTitle ? name.implicitWidth + 12 * root.look.v.borderGapSize : 40 * root.look.v.textSize / 11 * root.look.v.borderGapSize)
        readonly property real gapStart: root.look.v.borderGapPlace === "left" ? x0 + edge
            : root.look.v.borderGapPlace === "right" ? x1 - edge - gapLength : (x0 + x1 - gapLength) / 2

        readonly property string fill: path(0, false)
        readonly property string line: path(half, root.look.hasGap && !(moves && !root.look.hasTitle))
        readonly property bool moves: root.look.motion === "gap"
        readonly property real length: 2 * (x1 - x0 + y1 - y0) - 1.72 * root.look.v.cornerRadius - (root.look.hasTitle ? gapLength : 0)

        function path(inset: real, gap: bool): string {
            return Themes.panelPath(x0 + inset, y0 + inset, Math.max(x0 + 1, x1 - inset), Math.max(y0 + 1, y1 - inset),
                Math.max(0, root.look.v.cornerRadius - (root.look.v.corners === "pixel" ? 0 : inset)), root.look.v.corners, root.look.v.tornEdge,
                gap ? gapStart : 0, gap ? gapStart + gapLength : 0)
        }
    }

    // Slow, stepped motion instead of a new frame for every refresh of the screen.
    Timer {
        id: motionClock
        property real seconds: 0
        interval: 100
        repeat: true
        running: root.visible && ["glow", "gap", "drift"].includes(root.look.motion)
        onTriggered: seconds += 0.1
    }

    component PanelShape: Shape {
        property alias path: svg.path
        property alias fill: shapePath.fillColor
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            id: shapePath
            strokeColor: "transparent"
            PathSvg { id: svg; path: box.fill }
        }
    }

    component BorderShape: Shape {
        id: border
        property color stroke: root.look.line
        property real thickness: root.look.v.borderWidth
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: border.stroke
            strokeWidth: border.thickness
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            strokeStyle: box.moves || root.look.v.borderDashed ? ShapePath.DashLine : ShapePath.SolidLine
            readonly property real hole: 28 * root.look.v.textSize / 11 * root.look.v.borderGapSize
            dashPattern: box.moves ? [Math.max(1, box.length - hole) / border.thickness, hole / border.thickness]
                : [3 / border.thickness + 2, 2 / border.thickness + 2]
            dashOffset: box.moves ? -(root.clock * 24 % Math.max(1, box.length)) / border.thickness : 0
            PathSvg { path: box.line }
        }
    }

    // The parts below cost memory and drawing time, so each exists only while the look uses it.

    // Hard shadow, only where the panel doesn't cover it
    Loader {
        anchors.fill: parent
        active: box.drop > 0
        sourceComponent: Item {
            opacity: 0.6
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskInverted: true; maskSource: hole }
            PanelShape { anchors.fill: undefined; x: box.drop; y: box.drop; width: root.width; height: root.height; fill: "black" }
            PanelShape { id: hole; fill: "white"; visible: false; layer.enabled: true }
        }
    }

    // Fill
    PanelShape {
        visible: root.filled
        fill: root.look.alpha(root.look.v.backgroundColor, ["solid", "cover"].includes(root.look.v.background) ? 1 : root.look.v.opacity)
    }

    // Blurred picture
    Loader {
        anchors.fill: parent
        active: root.look.v.background === "cover" && root.picture.toString() !== ""
        sourceComponent: Item {
            visible: backPicture.status === Image.Ready
            Image {
                id: backPicture
                anchors.fill: parent
                source: root.picture
                sourceSize: Qt.size(128, 128)      // it gets blurred, so small is enough
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
            }
            PanelShape { id: cut; fill: "white"; visible: false; layer.enabled: true }
            MultiEffect {
                anchors.fill: parent
                source: backPicture
                autoPaddingEnabled: false
                blurEnabled: true
                blur: 1
                blurMax: 64
                maskEnabled: true
                maskSource: cut
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }
            PanelShape { fill: root.look.alpha(root.look.v.backgroundColor, 0.45 + 0.35 * root.look.v.opacity) }
        }
    }

    // Aurora: two curtains of light, painted once and then only moved
    Loader {
        anchors.fill: parent
        active: root.look.v.backdrop === "aurora" && root.filled
        sourceComponent: Item {
            id: sky
            clip: true
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: cutSky; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
            PanelShape { id: cutSky; fill: "white"; visible: false; layer.enabled: true }
            Repeater {
                model: 2
                Canvas {
                    id: curtain
                    required property int index
                    readonly property color light: index === 0 ? root.look.accent : root.look.bar
                    readonly property bool drifts: root.look.motion === "drift"
                    readonly property real wave: drifts ? root.clock * 2 * Math.PI : 0
                    width: 80       // small, because it gets stretched and is soft anyway
                    height: 36
                    smooth: true
                    transform: Scale { xScale: sky.width * 1.8 / width; yScale: Math.min(sky.height, sky.width * 1.5) / height }
                    x: -sky.width * 0.4 - (drifts ? (index === 0 ? 0.36 : -0.36) * sky.width * Math.cos(wave / (index === 0 ? 46 : 34)) : 0)
                    opacity: 0.725 + 0.275 * Math.cos(wave / (index === 0 ? 19 : 13))
                    onLightChanged: requestPaint()
                    onPaint: {
                        const c = getContext("2d")
                        c.clearRect(0, 0, width, height)
                        for (let y = 0; y < height; y++)
                            for (let x = 0; x < width; x++) {
                                c.fillStyle = Qt.rgba(light.r, light.g, light.b, Themes.auroraLight(x / (width - 1), y / (height - 1), index) * 0.42)
                                c.fillRect(x, y, 1, 1)
                            }
                    }
                }
            }
        }
    }

    // Glow around the outline. Blurred once, then only its opacity changes.
    Loader {
        anchors.fill: parent
        active: root.look.v.glow > 0 && root.look.v.border > 0
        opacity: root.look.v.glow * (root.look.motion === "glow" ? 0.7 + 0.3 * Math.cos(root.clock * 2 * Math.PI / 5) : 1)
        sourceComponent: Item {
            BorderShape { id: glowLine; visible: false; thickness: root.look.v.borderWidth + 2; layer.enabled: true }
            MultiEffect { anchors.fill: parent; source: glowLine; blurEnabled: true; blur: 1; blurMax: 14; brightness: 0.1 }
        }
    }

    // Outline and title
    Item {
        anchors.fill: parent
        layer.enabled: root.look.bare && root.look.v.glow === 0
        layer.effect: SoftShadow { shadowColor: root.look.lightText ? "black" : "white" }

        BorderShape { visible: root.look.bare && root.look.v.border > 0; stroke: root.look.alpha(root.look.edge, 0.45 * root.look.v.border); thickness: root.look.v.borderWidth + 1.5 }
        BorderShape { visible: root.look.v.border > 0 }

        Label {
            id: name
            look: root.look
            visible: root.look.hasTitle
            text: root.title
            // Half of it is outside the background, so it always needs an edge.
            style: Text.Outline
            color: root.look.accent
            font.weight: Font.Medium
            x: box.gapStart + (box.gapLength - width) / 2
            y: box.y0 + box.half - height / 2
            width: Math.min(implicitWidth, box.gapLength)
        }
    }
}

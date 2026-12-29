import QtQuick

// A bar in the look's style: smooth, thin segments, or blocks.
Item {
    id: root

    required property Look look
    property real value: 0              // 0 to 1
    property bool warns: false          // whether a high value is bad, for looks with a red zone

    readonly property string style: look.v.bars
    property bool glides: false         // moves smoothly to a value that is far away
    property bool showHead: false       // a handle at the end of the filled part

    // Goes to a new value in a few quick steps, for looks that sweep.
    property real shown: value || 0
    Behavior on shown {
        enabled: root.look.motion === "sweep"
        NumberAnimation { duration: 400 }
    }
    readonly property real cleanValue: Math.max(0, Math.min(1, shown))
    readonly property real split: warns && look.v.redZone ? 0.8 : 1

    implicitHeight: look.barHeight

    Item {
        anchors.fill: parent
        visible: root.style === "smooth"
        Rectangle { anchors.fill: parent; radius: height / 2; color: root.look.track }
        Rectangle {
            id: fillBar
            height: parent.height
            width: parent.width * root.cleanValue
            radius: height / 2
            color: root.cleanValue > root.split ? root.look.warning : root.look.bar
            // Only jumps glide. A step of a pixel or two isn't worth redrawing the screen for.
            Behavior on width {
                enabled: root.glides && Math.abs(root.cleanValue * root.width - fillBar.width) > 6
                NumberAnimation { duration: root.look.fade * 1.6; easing.type: Easing.OutCubic }
            }
        }
    }

    Row {
        id: cells
        anchors.fill: parent
        visible: root.style !== "smooth"
        spacing: root.style === "blocks" ? 2 : 1.5

        readonly property real wish: root.style === "blocks" ? Math.max(3, height) : 3
        readonly property int count: visible ? Math.max(1, Math.floor((width + spacing) / (wish + spacing))) : 0
        readonly property int lit: Math.round(root.cleanValue * count)

        Repeater {
            model: cells.count
            Rectangle {
                required property int index
                width: (cells.width - (cells.count - 1) * cells.spacing) / cells.count
                height: cells.height
                color: index >= cells.lit ? root.look.track : index >= Math.round(root.split * cells.count) ? root.look.warning : root.look.bar
            }
        }
    }

    Rectangle {
        readonly property real at: root.style === "smooth" ? fillBar.width : root.width * root.cleanValue
        height: Math.round(root.implicitHeight + Math.max(6, root.implicitHeight * 0.8))
        width: root.style === "segments" ? 4 : root.style === "blocks" ? Math.round(height * 0.6) : height
        radius: root.style === "smooth" ? height / 2 : 0
        x: Math.max(0, Math.min(root.width - width, at - width / 2))
        anchors.verticalCenter: parent.verticalCenter
        color: root.look.bar
        opacity: root.showHead ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: root.look.fade } }
    }
}

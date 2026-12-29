import QtQuick
import "shared" as Sysbox

// A name on the left and its value on the right, with dots between them if the look wants that.
Item {
    id: root

    required property Sysbox.Look look
    property string name
    property string value

    implicitHeight: label.implicitHeight

    Sysbox.Label {
        id: label
        look: root.look
        dim: true
        width: Math.min(implicitWidth, root.width - number.width - 8)
        text: root.name
    }
    Sysbox.Label {
        look: root.look
        dim: true
        visible: root.look.v.leaders && root.value !== ""
        opacity: 0.7
        anchors { left: label.right; right: number.left; leftMargin: 6; rightMargin: 6 }
        elide: Text.ElideNone
        clip: true
        horizontalAlignment: Text.AlignRight       // so that the dots of all rows line up
        text: visible ? ".".repeat(90) : ""
    }
    Sysbox.Label {
        id: number
        look: root.look
        width: Math.min(implicitWidth, root.width)
        anchors.right: parent.right
        text: root.value
        font.features: ({ "tnum": 1 })
    }
}

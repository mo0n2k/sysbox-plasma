import QtQuick

// A line between two parts, solid or dashed as the look wants.
Item {
    id: root
    required property Look look
    readonly property bool dashed: look.v.separator === "dashed"
    height: 1
    clip: true
    Row {
        spacing: 4
        Repeater {
            model: !root.visible ? 0 : root.dashed ? Math.ceil(root.width / 9) : 1
            Rectangle { width: root.dashed ? 5 : root.width; height: 1; color: root.look.alpha(root.look.text, 0.4) }
        }
    }
}

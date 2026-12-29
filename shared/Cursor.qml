import QtQuick

// A blinking block, as after the text in a terminal.
Rectangle {
    id: root
    required property Look look
    property real size: look.fontSize
    property bool lit: true
    width: Math.round(size * 0.55)
    height: size
    color: lit ? look.accent : "transparent"
    Timer { interval: 600; repeat: true; running: root.visible; onTriggered: root.lit = !root.lit }
}

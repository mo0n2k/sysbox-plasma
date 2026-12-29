import QtQuick

// One line of text. Too long: ends in "...", and scrolls slowly while `scrolling` is true.
Item {
    id: root

    required property Look look
    property alias text: still.text
    property alias font: still.font
    property alias color: still.color
    property alias scaleFactor: still.scaleFactor
    property alias horizontalAlignment: still.horizontalAlignment
    property bool scrolling: false
    property bool cursor: false          // a blinking block after the text

    readonly property real space: 48
    readonly property bool active: scrolling && look.fade > 0 && moving.implicitWidth > width

    implicitWidth: still.implicitWidth
    implicitHeight: still.implicitHeight
    clip: true

    Label {
        id: still
        look: root.look
        width: parent.width - (root.cursor ? block.width + 5 : 0)
        visible: !root.active
    }

    Cursor {
        id: block
        look: root.look
        visible: root.cursor && !root.active
        size: still.font.pixelSize
        anchors.verticalCenter: parent.verticalCenter
        x: (still.horizontalAlignment === Text.AlignHCenter ? (still.width + still.paintedWidth) / 2 : still.paintedWidth) + 5
    }

    Row {
        id: strip
        visible: root.active
        spacing: root.space
        Label { id: moving; look: root.look; text: root.text; font: root.font; color: root.color; elide: Text.ElideNone }
        Label { look: root.look; text: root.text; font: root.font; color: root.color; elide: Text.ElideNone }
    }

    SequentialAnimation {
        running: root.active
        loops: Animation.Infinite
        onStopped: strip.x = 0
        PauseAnimation { duration: 700 }
        NumberAnimation {
            target: strip; property: "x"
            from: 0; to: -(moving.implicitWidth + root.space)
            duration: (moving.implicitWidth + root.space) * 28
        }
    }
}

import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: root

    required property Look look
    property alias icon: glyph.source
    property string name            // read out by screen readers
    signal clicked

    implicitWidth: Math.round(look.fontSize * 2)
    implicitHeight: implicitWidth
    radius: look.v.corners === "pixel" ? 0 : height / 2
    color: look.alpha(look.baseText, tap.pressed ? 0.25 : hover.hovered && enabled ? 0.15 : 0)
    opacity: enabled ? 1 : 0.35

    Accessible.role: Accessible.Button
    Accessible.name: name
    Accessible.onPressAction: root.clicked()

    Kirigami.Icon {
        id: glyph
        anchors.centerIn: parent
        width: Math.round(root.height * 0.62)
        height: width
        isMask: true
        color: root.look.text
    }
    HoverHandler { id: hover }
    TapHandler { id: tap; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.clicked() }
}

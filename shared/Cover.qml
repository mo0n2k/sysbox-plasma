import QtQuick
import org.kde.kirigami as Kirigami

// A rounded picture, or a music note when there is none.
Item {
    id: root

    required property Look look
    property url source
    readonly property bool ready: picture.status === Image.Ready

    Rectangle {
        anchors.fill: parent
        visible: !root.ready
        radius: root.look.pictureRadius
        color: root.look.track
        Text {
            anchors.centerIn: parent
            text: "\u266A"
            color: root.look.dim
            font.pixelSize: Math.max(1, Math.round(parent.height * 0.5))
        }
    }

    Kirigami.ShadowedImage {
        id: picture
        anchors.fill: parent
        visible: root.ready
        source: root.source
        sourceSize: Qt.size(640, 640)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        mipmap: true
        radius: root.look.pictureRadius
        color: "transparent"
    }
}

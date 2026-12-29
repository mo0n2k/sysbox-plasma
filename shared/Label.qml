import QtQuick

Text {
    required property Look look
    property bool dim: false
    property real scaleFactor: 1

    color: dim ? look.dim : look.text
    font.family: look.family
    font.pixelSize: Math.round(look.fontSize * scaleFactor)
    textFormat: Text.PlainText
    elide: Text.ElideRight
    maximumLineCount: 1
    style: look.bare ? Text.Outline : Text.Normal
    styleColor: look.edge
}

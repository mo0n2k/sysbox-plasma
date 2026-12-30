import QtQuick

// Resizes the widget on the desktop when its settings change what it shows. Nothing else may resize it: while
// the computer starts, or a screen comes or goes, the desktop is hidden or has no size for a moment.
// What it last fitted is kept in the settings, so a size chosen by hand stays until the next change.
Timer {
    id: root

    required property Item view
    required property var settings
    required property string wants       // the settings that decide the size, as text
    required property real wantedHeight
    required property int wantedColumns
    property bool ready: true            // false while it isn't known yet what there is to show

    // The least size the desktop may give the widget, set while it looks for room
    property size least: Qt.size(0, 0)

    // Long enough for the first readings after the start, short after a change in the settings
    property bool started: false
    interval: !ready ? 10000 : started ? 100 : 2000
    running: true

    onWantsChanged: restart()
    onTriggered: { started = true; fit() }

    // The desktop's own frame around a widget. Elsewhere, such as in a panel, there is none.
    function frame(): Item {
        for (let i = view.parent; i; i = i.parent)
            if (i.layout && typeof i.layout.positionItem === "function" && typeof i.layout.releaseSpace === "function")
                return i
        return null
    }

    function fit() {
        if (wants === settings.fittedTo)
            return
        const item = frame()
        if (!item)
            return
        const desk = item.layout, height = Math.ceil(wantedHeight), before = settings.fittedColumns
        if (!view.visible || desk.relayoutLock || desk.width <= 0 || desk.height <= 0 || item.width <= 0 || item.height <= 0) {
            interval = 2000
            restart()
            return
        }
        if (height !== settings.fittedHeight || wantedColumns !== before) {
            // The desktop rounds sizes to its grid, so go up to the next step instead of losing a few pixels.
            const step = desk.cellHeight || 1
            const tall = Math.min(Math.ceil((height + item.topPadding + item.bottomPadding) / step) * step, desk.height)
            const wide = Math.min(item.width * (before > 0 ? wantedColumns / before : 1), desk.width)
            // The same steps as when the widget is resized by hand. Without `least`, a widget that has no room
            // to grow would be squeezed to its smallest size instead of moving to a free spot.
            desk.releaseSpace(item)
            least = Qt.size(wide - item.leftPadding - item.rightPadding, tall - item.topPadding - item.bottomPadding)
            item.width = wide
            item.height = tall
            desk.positionItem(item)
            least = Qt.size(0, 0)
            desk.save()
        }
        settings.fittedHeight = height
        settings.fittedColumns = wantedColumns
        settings.fittedTo = wants
    }
}

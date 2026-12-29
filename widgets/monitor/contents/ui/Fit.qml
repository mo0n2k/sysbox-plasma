import QtQuick

// Resizes the widget on the desktop when what it shows gets taller or shorter. The size it fitted last is
// kept in the settings, so a size chosen by hand stays until the stats or the look change.
Timer {
    id: root

    required property Item view
    required property var settings
    required property real wantedHeight
    required property int wantedColumns
    property bool ready: true            // false while it isn't known yet what there is to show

    // Long enough for the first readings after the start, short after a change in the settings
    property bool started: false
    interval: !ready ? 10000 : started ? 100 : 2000
    running: true

    onWantedHeightChanged: restart()
    onWantedColumnsChanged: restart()
    onTriggered: { started = true; fit() }

    // The desktop's own frame around a widget. Elsewhere, such as in a panel, there is none.
    function frame(): Item {
        for (let i = view.parent; i; i = i.parent)
            if (i.layout && typeof i.layout.positionItem === "function" && typeof i.layout.releaseSpace === "function")
                return i
        return null
    }

    function fit() {
        const height = Math.ceil(wantedHeight), columns = wantedColumns, item = frame()
        if (!item || height <= 0 || height === settings.fittedHeight && columns === settings.fittedColumns)
            return
        const before = settings.fittedColumns
        // The same steps as when the widget is resized by hand
        item.layout.releaseSpace(item)
        // The desktop rounds sizes to its grid, so go up to the next step instead of losing a few pixels.
        const step = item.layout.cellHeight || 1
        item.height = Math.min(Math.ceil((height + item.topPadding + item.bottomPadding) / step) * step, item.layout.height)
        if (before > 0 && before !== columns)
            item.width = Math.min(item.width * columns / before, item.layout.width)
        item.layout.positionItem(item)
        item.layout.save()
        settings.fittedHeight = height
        settings.fittedColumns = columns
    }
}

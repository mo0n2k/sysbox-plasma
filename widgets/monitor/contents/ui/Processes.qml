import QtQuick
import org.kde.kitemmodels as Models
import org.kde.ksysguard.process as Process
import "shared" as Sysbox
import "stats.js" as Stats

// The programs that use the most of something.
Column {
    id: root

    required property Sysbox.Look look
    required property string attribute       // "usage" or "memory"
    required property int cores             // the share is of the whole processor, like the cpu stat
    property int count: 4

    Process.ProcessDataModel {
        id: processes
        flatList: true
        enabledAttributes: ["name", root.attribute]
    }
    Models.KSortFilterProxyModel {
        id: sorted
        sourceModel: processes
        sortColumn: 1
        sortRole: Process.ProcessDataModel.Value
        sortOrder: Qt.DescendingOrder
    }

    Repeater {
        model: root.count
        StatRow {
            required property int index
            property var entry: ["", 0]
            look: root.look
            width: root.width
            name: entry[0] || Stats.missing
            value: entry[0] === "" ? "" : root.attribute === "usage" ? Stats.fixed(entry[1] / root.cores, 1, "%") : Stats.bytes(entry[1] * 1024)
            function read() {
                const at = c => sorted.data(sorted.index(index, c), Process.ProcessDataModel.Value)
                entry = [at(0) ?? "", at(1) ?? 0]
            }
        }
    }

    function read() {
        for (const c of children)
            if (c.read)
                c.read()
    }
}

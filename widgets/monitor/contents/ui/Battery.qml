import QtQuick
import org.kde.plasma.private.battery as Power

// The computer's own battery, from the same module as Plasma's battery widget.
Item {
    readonly property bool present: model.hasInternalBatteries
    property var values: ({})

    Power.BatteryControlModel {
        id: model
        onDataChanged: Qt.callLater(refresh)
        onRowsInserted: Qt.callLater(refresh)
        onPluggedInChanged: Qt.callLater(refresh)
    }
    Component.onCompleted: refresh()

    function refresh() {
        for (let i = 0; i < model.rowCount(); i++) {
            const at = model.index(i, 0)
            if (!model.data(at, Power.BatteryControlModel.IsPowerSupply))
                continue
            const state = model.data(at, Power.BatteryControlModel.ChargeState)
            values = {
                "battery/percent": model.data(at, Power.BatteryControlModel.Percent),
                "battery/state": state === Power.BatteryControlModel.Charging ? "charging"
                    : state === Power.BatteryControlModel.FullyCharged ? "full"
                    : state === Power.BatteryControlModel.Discharging ? "on battery" : "plugged in"
            }
            return
        }
    }
}

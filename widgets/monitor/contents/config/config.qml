import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: "Stats"
        icon: "utilities-system-monitor"
        source: "ConfigStats.qml"
    }
    ConfigCategory {
        name: "Look"
        icon: "preferences-desktop-theme"
        source: "ConfigLook.qml"
    }
}

import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: "General"
        icon: "configure"
        source: "ConfigGeneral.qml"
    }
    ConfigCategory {
        name: "Look"
        icon: "preferences-desktop-theme"
        source: "ConfigLook.qml"
    }
}

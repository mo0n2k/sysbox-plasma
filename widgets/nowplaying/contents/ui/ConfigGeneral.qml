import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_playerMode: player.currentIndex
    property alias cfg_layoutMode: layout.currentIndex
    property alias cfg_coverSize: cover.value
    property alias cfg_accentFromCover: accent.checked
    property alias cfg_showCover: showCover.checked
    property alias cfg_showArtist: showArtist.checked
    property alias cfg_showAlbum: showAlbum.checked
    property alias cfg_showBar: showBar.checked
    property alias cfg_showTimes: showTimes.checked
    property alias cfg_buttonMode: buttons.currentIndex

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: player
            Kirigami.FormData.label: "Player:"
            model: ["Spotify when it's open, otherwise any", "Any player"]
        }
        QQC2.ComboBox {
            id: layout
            Kirigami.FormData.label: "Layout:"
            model: ["Wide (cover on the left)", "Tall (cover on top)"]
        }
        QQC2.CheckBox { id: showCover; Kirigami.FormData.label: "Show:"; text: "album cover" }
        QQC2.CheckBox { id: showArtist; text: "artist" }
        QQC2.CheckBox { id: showAlbum; text: "album" }
        QQC2.CheckBox { id: showBar; text: "progress bar" }
        QQC2.CheckBox { id: showTimes; text: "time and length" }
        QQC2.ComboBox {
            id: buttons
            Kirigami.FormData.label: "Buttons:"
            model: ["When the mouse is over the widget", "Always", "Never"]
        }
        QQC2.SpinBox {
            id: cover
            Kirigami.FormData.label: "Album cover size:"
            enabled: showCover.checked
            from: 30; to: 100; stepSize: 5
            textFromValue: v => v + "%"
            valueFromText: t => parseInt(t)
        }
        QQC2.CheckBox { id: accent; Kirigami.FormData.label: "Accent color:"; text: "take it from the album cover" }
    }
}

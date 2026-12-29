import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtCore
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQC
import "themes.js" as Themes

// The settings page for a widget's look. It edits one setting, "look", which holds a theme as text.
KCM.SimpleKCM {
    id: page

    property string cfg_look
    property bool hasPicture: false      // the widget has a picture to use as a background
    property bool hasStats: false        // the widget has graphs, rows and values that can be too high
    property string sampleTitle: "sysbox"

    readonly property var v: Themes.read(cfg_look)

    function apply(values: var) { cfg_look = JSON.stringify(Themes.clean(values)) }
    function set(key: string, value: var) {
        const values = Themes.clean(v)
        values[key] = value
        apply(values)
    }
    function hex(c: color): string {
        return "#" + [c.r, c.g, c.b].map(x => Math.round(x * 255).toString(16).padStart(2, "0")).join("").toUpperCase()
    }
    function same(theme: var): bool {
        const a = Themes.clean(theme)
        for (const key in a)
            if (key !== "animate" && a[key] !== v[key])
                return false
        return true
    }

    // Saved themes are shared by all sysbox widgets.
    Settings {
        id: store
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/sysbox-widgets.conf"
        category: "Themes"
        property string saved: "[]"
    }
    readonly property var savedThemes: {
        try {
            const list = JSON.parse(store.saved)
            return Array.isArray(list) ? list.filter(t => t && typeof t.name === "string") : []
        } catch (e) { return [] }
    }
    function save(name: string, look: var) {
        const entry = Themes.clean(look)
        entry.name = name
        store.saved = JSON.stringify(savedThemes.filter(t => t.name !== name).concat([entry]))
    }
    function forget(name: string) { store.saved = JSON.stringify(savedThemes.filter(t => t.name !== name)) }

    component Choice: QQC2.ComboBox {
        required property string key
        property var options: Themes.choices[key]
        property var names: ({})
        model: options.map(o => names[o] ?? o)
        currentIndex: options.indexOf(page.v[key])
        onActivated: i => page.set(key, options[i])
    }
    component Toggle: QQC2.CheckBox {
        required property string key
        checked: page.v[key]
        onToggled: page.set(key, checked)
    }
    component Amount: QQC2.Slider {
        required property string key
        implicitWidth: Kirigami.Units.gridUnit * 14
        from: Themes.limits[key][0]
        to: Themes.limits[key][1]
        value: page.v[key]
        onMoved: page.set(key, Math.round(value * 100) / 100)
    }
    component Pick: KQC.ColorButton {
        required property string key
        color: page.v[key] ?? "transparent"
        onAccepted: c => page.set(key, page.hex(c))
    }
    // A color that follows another one until the user picks their own.
    component OwnColor: RowLayout {
        id: own
        required property string key
        required property string usual
        QQC2.CheckBox {
            text: "own color"
            checked: page.v[own.key] !== null
            onToggled: page.set(own.key, checked ? page.v[own.usual] : null)
        }
        Pick { key: own.key; visible: page.v[own.key] !== null }
    }
    component Head: Kirigami.Separator { Kirigami.FormData.isSection: true }

    header: Rectangle {
        implicitHeight: 150
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#2B3157" }
            GradientStop { position: 0.55; color: "#4A6C92" }
            GradientStop { position: 1; color: "#C9A7A4" }
        }
        Look { id: sampleLook; json: page.cfg_look }
        Panel {
            id: sample
            look: sampleLook
            title: page.sampleTitle
            anchors.centerIn: parent
            width: Math.min(parent.width - 24, 300)
            height: 118
            Column {
                x: sample.inner.x
                y: sample.inner.y + (sample.inner.height - height) / 2
                width: sample.inner.width
                spacing: sampleLook.gap * 0.6
                Row {
                    width: parent.width
                    Label { look: sampleLook; text: "Preview"; color: sampleLook.accent; font.weight: Font.Medium; scaleFactor: 1.18; width: parent.width - value.width }
                    Label { id: value; look: sampleLook; text: "65%"; scaleFactor: 1.18 }
                }
                Bar { look: sampleLook; width: parent.width; value: 0.65 }
                Label { look: sampleLook; dim: true; width: parent.width; text: "quieter text" }
            }
        }
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        Flow {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: Themes.builtIn.concat(page.savedThemes)
                Rectangle {
                    id: swatch
                    required property var modelData
                    required property int index
                    readonly property bool mine: index >= Themes.builtIn.length

                    width: 104
                    height: 58
                    radius: 6
                    color: "#4A6C92"
                    border.width: page.same(modelData) || tile.activeFocus ? 2 : 0
                    border.color: Kirigami.Theme.highlightColor

                    Look {
                        id: tileLook
                        json: JSON.stringify(Object.assign({}, swatch.modelData, { textSize: 9, spacing: 0.6, animate: false, borderTitle: false }))
                    }
                    Panel {
                        id: tile
                        anchors { fill: parent; margins: 5 }
                        look: tileLook
                        activeFocusOnTab: true
                        Accessible.role: Accessible.Button
                        Accessible.name: swatch.modelData.name + " theme"
                        Accessible.onPressAction: page.apply(swatch.modelData)
                        Keys.onSpacePressed: page.apply(swatch.modelData)
                        Label {
                            look: tileLook
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: -5
                            width: Math.min(implicitWidth, parent.width - 12)
                            text: swatch.modelData.name
                            color: tileLook.accent
                        }
                        Bar {
                            look: tileLook
                            width: 40
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 }
                            value: 0.6
                        }
                    }
                    TapHandler { onTapped: page.apply(swatch.modelData) }
                    QQC2.ToolButton {
                        visible: swatch.mine
                        anchors { right: parent.right; top: parent.top }
                        width: 20; height: 20
                        icon.name: "edit-delete-remove"
                        text: "Delete " + swatch.modelData.name
                        display: QQC2.AbstractButton.IconOnly
                        onClicked: page.forget(swatch.modelData.name)
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            QQC2.TextField {
                id: themeName
                Layout.fillWidth: true
                placeholderText: "Name for this look"
                maximumLength: 40
            }
            QQC2.Button {
                text: "Save theme"
                enabled: themeName.text.trim() !== ""
                onClicked: { page.save(themeName.text.trim(), page.v); themeName.clear() }
            }
            QQC2.Button {
                text: "Copy"
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: "Copy this look as text, to share it"
                onClicked: { clipboard.text = Themes.share(themeName.text.trim(), page.v); clipboard.selectAll(); clipboard.copy(); message.show("Copied. Paste it anywhere to share it.", false) }
            }
            QQC2.Button {
                text: "Paste"
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: "Use a theme someone shared, also from the sysbox Mac app"
                onClicked: {
                    clipboard.clear()
                    clipboard.paste()
                    const theme = Themes.parseShared(clipboard.text)
                    if (!theme)
                        return message.show("The clipboard doesn't hold a sysbox theme.", true)
                    page.apply(theme.look)
                    themeName.text = theme.name
                    message.show("Using “" + theme.name + "”. Save it to keep it in the list.", false)
                }
            }
            TextEdit { id: clipboard; visible: false; textFormat: TextEdit.PlainText }
        }

        Kirigami.InlineMessage {
            id: message
            Layout.fillWidth: true
            function show(what: string, bad: bool) {
                text = what
                type = bad ? Kirigami.MessageType.Warning : Kirigami.MessageType.Positive
                visible = true
            }
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true

            Head { Kirigami.FormData.label: "Background" }
            Choice {
                Kirigami.FormData.label: "Background:"
                key: "background"
                options: page.hasPicture ? ["solid", "see-through", "cover", "none"] : ["solid", "see-through", "none"]
                names: ({ cover: "blurred cover" })
                currentIndex: options.indexOf(page.v.background === "frosted" ? "see-through" : page.v.background)
            }
            Amount { Kirigami.FormData.label: "Strength:"; key: "opacity"; enabled: !["solid", "none"].includes(page.v.background) }
            Pick { Kirigami.FormData.label: "Color:"; key: "backgroundColor"; enabled: page.v.background !== "none" }
            QQC2.CheckBox {
                text: "aurora"
                enabled: page.v.background !== "none"
                checked: page.v.backdrop === "aurora"
                onToggled: page.set("backdrop", checked ? "aurora" : "none")
            }

            Head { Kirigami.FormData.label: "Outline" }
            Choice { Kirigami.FormData.label: "Corners:"; key: "corners" }
            Amount { Kirigami.FormData.label: "Roundness:"; key: "cornerRadius" }
            Amount { Kirigami.FormData.label: "Strength:"; key: "border" }
            Amount { Kirigami.FormData.label: "Thickness:"; key: "borderWidth"; enabled: page.v.border > 0 }
            OwnColor { Kirigami.FormData.label: "Color:"; key: "borderColor"; usual: "textColor"; enabled: page.v.border > 0 }
            Toggle { key: "borderDashed"; text: "dashed"; enabled: page.v.border > 0 }
            Toggle { key: "borderGap"; text: "gap at the top"; enabled: page.v.border > 0 }
            Toggle { key: "borderTitle"; text: "name in the gap"; visible: page.v.borderGap }
            Choice { Kirigami.FormData.label: "Gap place:"; key: "borderGapPlace"; visible: page.v.borderGap }
            Amount { Kirigami.FormData.label: "Gap size:"; key: "borderGapSize"; visible: page.v.borderGap }
            Amount { Kirigami.FormData.label: "Glow:"; key: "glow" }
            Toggle { key: "tornEdge"; text: "torn bottom edge" }
            Toggle { key: "shadow"; text: "hard shadow"; enabled: page.v.background !== "none" }

            Head { Kirigami.FormData.label: page.hasStats ? "Bars and graphs" : "Bar" }
            Choice { Kirigami.FormData.label: "Style:"; key: "bars" }
            Amount { Kirigami.FormData.label: "Size:"; key: "barSize" }
            OwnColor { Kirigami.FormData.label: "Color:"; key: "barColor"; usual: "accentColor" }
            Toggle { key: "redZone"; text: "red above 80%"; visible: page.hasStats }
            Choice { Kirigami.FormData.label: "Graphs:"; key: "graph"; visible: page.hasStats }

            Head { Kirigami.FormData.label: "Rows"; visible: page.hasStats }
            Toggle { key: "leaders"; text: "dots between name and value"; visible: page.hasStats }
            Choice { Kirigami.FormData.label: "Divider:"; key: "separator"; visible: page.hasStats }

            Head { Kirigami.FormData.label: "Text" }
            Choice { Kirigami.FormData.label: "Font:"; key: "font" }
            Amount { Kirigami.FormData.label: "Size:"; key: "textSize" }
            Pick { Kirigami.FormData.label: "Text color:"; key: "textColor" }
            Pick { Kirigami.FormData.label: "Accent color:"; key: "accentColor" }
            Amount { Kirigami.FormData.label: "Spacing:"; key: "spacing" }

            Head { Kirigami.FormData.label: "Motion" }
            Toggle { key: "animate"; text: "animate" }
            Choice {
                Kirigami.FormData.label: "What moves:"
                key: "motion"
                visible: page.v.animate
                options: Themes.choices.motion.filter(m => (sampleLook.allows(m) && (m !== "sweep" || page.hasStats)) || m === page.v.motion)
                names: ({ automatic: "fits the look", still: "nothing", glow: "glow breathes", gap: "gap travels",
                    cursor: "cursor blinks", sweep: "bars sweep", drift: "aurora drifts" })
            }
        }
    }
}

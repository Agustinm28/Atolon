import QtQuick
import qs.components
import qs.config
import qs.platform.kde

// Qué fondos entran en el cambio al azar: los mismos filtros que usa el plugin.
Column {
    id: root

    readonly property var filters: (Live.view?.filters ?? []).map((item, index) => Object.assign({ index }, item))
    readonly property var names: ({
        favor: I18n.tr("Solo los favoritos"), scene: I18n.tr("Escena"), web: I18n.tr("Web"), video: I18n.tr("Video"),
        Everyone: I18n.tr("Para todos"), Questionable: I18n.tr("Dudoso"), Mature: I18n.tr("Adulto")
    })

    width: parent ? parent.width : 0
    spacing: 12
    topPadding: 4
    bottomPadding: 8

    Repeater {
        model: [
            { type: "favor", title: "" },
            { type: "type", title: I18n.tr("Tipo") },
            { type: "contentrating", title: I18n.tr("Edad") },
            { type: "tags", title: I18n.tr("Género") },
            { type: "playlist", title: I18n.tr("Listas de Wallpaper Engine") }
        ]
        Column {
            id: section
            required property var modelData
            readonly property var items: root.filters.filter(f => f.type === modelData.type)
            visible: items.length > 0
            x: 16
            width: root.width - 32
            spacing: 6
            Label { visible: text !== ""; text: section.modelData.title; color: Theme.textMuted }
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: section.items
                    Pressable {
                        id: chip
                        required property var modelData
                        width: name.width + 24
                        height: 28
                        radius: height / 2
                        filled: true
                        onClicked: Live.change(["filter", String(modelData.index), String(!modelData.on)])
                        Rectangle { anchors.fill: parent; visible: chip.modelData.on; radius: parent.radius; color: Theme.accent }
                        Label {
                            id: name
                            anchors.centerIn: parent
                            text: root.names[chip.modelData.key] ?? chip.modelData.text
                            color: chip.modelData.on ? Theme.accentText : Theme.text
                        }
                    }
                }
            }
        }
    }
}

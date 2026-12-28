import QtQuick
import qs.components
import qs.config
import qs.platform.kde

Column {
    id: root

    width: parent ? parent.width : 0
    spacing: 20

    Group {
        title: I18n.tr("Acomodar ventanas")
        ShortcutOption {
            title: I18n.tr("Atajo")
            help: I18n.tr("Muestra los diseños para la ventana activa")
            keys: Session.tiles ? Session.tilesKeys : ""
            busy: Session.busy
            onPicked: (key, keys) => Session.run(["tiles", "on", String(key), keys])
            onCleared: Session.run(["tiles", "off"])
        }
        NumberOption {
            title: I18n.tr("Separación entre ventanas")
            note: I18n.tr("También con los bordes de la pantalla. Vale para las que acomodes desde ahora")
            to: 32; step: 2; unit: " px"
            zero: I18n.tr("Ninguna")
            value: Config.tiles.gap
            onChanged: v => Config.tiles.gap = v
        }
    }
    Label {
        visible: Session.error !== "" && !Session.busy
        width: parent.width
        text: I18n.tr("No se pudo completar: ") + I18n.error(Session.error)
        color: Theme.attention
        wrapMode: Text.Wrap
        maximumLineCount: 4
    }

    Group {
        title: I18n.tr("Diseños")
        Item {
            width: parent.width
            height: cards.y + cards.height + 12
            Label {
                id: hint
                x: 16
                y: 10
                width: parent.width - 32
                text: I18n.tr("Tocá un diseño para mostrarlo u ocultarlo en el selector")
                color: Theme.textMuted
                wrapMode: Text.Wrap
                maximumLineCount: 2
            }
            Grid {
                id: cards
                x: 16
                y: hint.y + hint.height + 12
                columns: 3
                spacing: 12

                Repeater {
                    model: TileLayouts.list
                    Pressable {
                        id: card
                        required property var modelData
                        readonly property bool shown: !Array.from(Config.tiles.hidden).includes(modelData.id)
                        width: Math.floor((root.width - 56) / 3)
                        height: Math.round(width * 0.56)
                        onClicked: TileLayouts.toggle(modelData.id)

                        Rectangle {
                            anchors.fill: parent
                            color: "transparent"
                            radius: Theme.radiusSmall
                            border.width: card.shown ? 2 : 1
                            border.color: card.shown ? Theme.accent : Theme.border
                        }
                        Item {
                            id: preview
                            anchors { fill: parent; margins: 10 }
                            opacity: card.shown ? 1 : 0.4
                            Repeater {
                                model: card.modelData.zones
                                Rectangle {
                                    required property var modelData
                                    x: modelData[0] * preview.width + 2
                                    y: modelData[1] * preview.height + 2
                                    width: modelData[2] * preview.width - 4
                                    height: modelData[3] * preview.height - 4
                                    radius: Theme.radiusSmall / 2
                                    color: Theme.surfaceHover
                                    border.width: 1
                                    border.color: Theme.border
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import qs.components
import qs.config

// Selector de una opción entre pocas: [{ value, text?, icon? }].
Rectangle {
    id: root

    property var options: []
    property var current
    signal picked(var value)

    width: row.width + 6
    height: 34
    radius: Theme.radiusSmall
    color: Theme.surface

    Row {
        id: row
        x: 3
        y: 3
        spacing: 2

        Repeater {
            model: root.options
            Rectangle {
                id: option
                required property var modelData
                readonly property bool on: modelData.value === root.current
                width: Math.max(34, inner.width + 20)
                height: 28
                radius: Math.max(2, Theme.radiusSmall - 2)
                color: on ? Theme.accent : "transparent"

                Pressable {
                    anchors.fill: parent
                    radius: parent.radius
                    onClicked: if (!option.on) root.picked(option.modelData.value)
                }
                Row {
                    id: inner
                    anchors.centerIn: parent
                    spacing: 6
                    Symbol { visible: text !== ""; text: option.modelData.icon ?? ""; font.pixelSize: 18; color: option.on ? Theme.accentText : Theme.text }
                    Label { anchors.verticalCenter: parent.verticalCenter; visible: text !== ""; text: option.modelData.text ?? ""; color: option.on ? Theme.accentText : Theme.text }
                }
            }
        }
    }
}

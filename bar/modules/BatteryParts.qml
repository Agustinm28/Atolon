import QtQuick
import qs.components
import qs.config
import qs.services

// Auriculares con una batería en cada parte: un solo nombre y sus niveles, uno al lado del otro.
Item {
    id: root

    required property var group

    height: 72

    Symbol { x: 10; anchors.verticalCenter: parent.verticalCenter; text: root.group.icon }
    Label { x: 42; y: 10; width: parent.width - x - 10; text: root.group.name }
    Row {
        id: parts
        x: 42
        y: 33
        width: parent.width - x - 10
        spacing: 12

        Repeater {
            model: root.group.parts
            Item {
                id: part
                required property var modelData
                readonly property bool low: Batteries.low(modelData)
                width: (parts.width - parts.spacing * (root.group.parts.length - 1)) / root.group.parts.length
                height: 25

                Row {
                    spacing: 4
                    Symbol { height: 16; text: Batteries.partIcon(part.modelData); font.pixelSize: 16; color: part.low ? Theme.attention : Theme.textMuted }
                    Label { height: 16; verticalAlignment: Text.AlignVCenter; text: Batteries.level(part.modelData); color: part.low ? Theme.attention : Theme.textMuted }
                    Symbol { visible: Batteries.charging(part.modelData); height: 16; text: "bolt"; font.pixelSize: 14; color: Theme.accent }
                }
                Rectangle {
                    y: 21
                    width: parent.width
                    height: 4
                    radius: 2
                    color: Theme.surfaceHover
                    Rectangle { visible: Batteries.known(part.modelData); width: Math.max(parent.height, parent.width * part.modelData.percentage); height: parent.height; radius: 2; color: part.low ? Theme.attention : Theme.accent }
                }
            }
        }
    }
}

import QtQuick
import qs.components
import qs.config
import qs.services

// Dispositivo con varias baterías: un solo nombre y sus niveles, uno al lado del otro.
Item {
    id: root

    required property var group
    readonly property int columns: Math.min(3, group.parts.length)

    height: parts.y + parts.height + 14

    Symbol { x: 10; anchors.verticalCenter: parent.verticalCenter; text: root.group.icon }
    Label { x: 42; y: 10; width: parent.width - x - 10; text: root.group.name }
    Grid {
        id: parts
        x: 42
        y: 33
        width: parent.width - x - 10
        columns: root.columns
        columnSpacing: 12
        rowSpacing: 10

        Repeater {
            model: root.group.parts
            Item {
                id: part
                required property var modelData
                readonly property var device: modelData.device
                readonly property bool low: Batteries.low(device)
                readonly property color ink: low ? Theme.attention : Theme.textMuted
                width: (parts.width - parts.columnSpacing * (root.columns - 1)) / root.columns
                height: 25

                Row {
                    id: line
                    spacing: 4
                    Symbol { visible: part.modelData.icon !== ""; height: 16; text: part.modelData.icon; font.pixelSize: 16; color: part.ink }
                    Label {
                        visible: part.modelData.icon === ""
                        width: Math.min(implicitWidth, part.width - level.width - line.spacing - (bolt.visible ? bolt.width + line.spacing : 0))
                        height: 16
                        verticalAlignment: Text.AlignVCenter
                        text: part.modelData.label
                        color: part.ink
                    }
                    Label { id: level; height: 16; verticalAlignment: Text.AlignVCenter; text: Batteries.percent(part.device) + I18n.tr(" %"); color: part.ink }
                    Symbol { id: bolt; visible: Batteries.charging(part.device); height: 16; text: "bolt"; font.pixelSize: 14; color: Theme.accent }
                }
                Rectangle {
                    y: 21
                    width: parent.width
                    height: 4
                    radius: 2
                    color: Theme.surfaceHover
                    Rectangle { width: Math.max(parent.height, parent.width * part.device.percentage); height: parent.height; radius: 2; color: part.low ? Theme.attention : Theme.accent }
                }
            }
        }
    }
}

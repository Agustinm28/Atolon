import QtQuick
import qs.components
import qs.config
import qs.services

// Nombre y nivel de un dispositivo.
Item {
    id: root

    required property var group
    readonly property var device: group.device
    readonly property bool low: Batteries.low(device)

    height: 52

    Symbol { x: 10; anchors.verticalCenter: parent.verticalCenter; text: root.group.icon }
    Label { x: 42; y: 10; width: level.x - x - 10; text: root.group.name }
    Label {
        id: level
        x: parent.width - width - 10
        y: 10
        text: (Batteries.charging(root.device) ? I18n.tr("Cargando") + " · " : "") + Batteries.level(root.device)
        color: root.low ? Theme.attention : Theme.textMuted
    }
    Rectangle {
        x: 42
        y: 34
        width: parent.width - x - 10
        height: 4
        radius: 2
        color: Theme.surfaceHover
        Rectangle { visible: Batteries.known(root.device); width: Math.max(parent.height, parent.width * root.device.percentage); height: parent.height; radius: 2; color: root.low ? Theme.attention : Theme.accent }
    }
}

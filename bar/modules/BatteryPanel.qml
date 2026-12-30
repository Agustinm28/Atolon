import QtQuick
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Nombre y nivel de cada batería.
Column {
    id: root

    signal done

    width: 300

    Label {
        visible: Batteries.list.length === 0
        width: parent.width
        height: 56
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: I18n.tr("Ningún dispositivo informa su batería")
        color: Theme.textMuted
    }
    Repeater {
        model: Batteries.list
        Item {
            id: row
            required property var modelData
            readonly property bool low: Batteries.low(modelData)
            width: root.width
            height: 52

            Symbol { x: 10; anchors.verticalCenter: parent.verticalCenter; text: Batteries.icon(row.modelData) }
            Label { x: 42; y: 10; width: level.x - x - 10; text: Batteries.name(row.modelData) }
            Label {
                id: level
                x: parent.width - width - 10
                y: 10
                text: (Batteries.charging(row.modelData) ? I18n.tr("Cargando") + " · " : "") + Batteries.percent(row.modelData) + I18n.tr(" %")
                color: row.low ? Theme.attention : Theme.textMuted
            }
            Rectangle {
                x: 42
                y: 34
                width: parent.width - x - 10
                height: 4
                radius: 2
                color: Theme.surfaceHover
                Rectangle { width: Math.max(parent.height, parent.width * row.modelData.percentage); height: parent.height; radius: 2; color: row.low ? Theme.attention : Theme.accent }
            }
        }
    }
    Pressable {
        width: root.width
        height: 36
        onClicked: {
            root.done();
            Desktop.openAtolonSettings("power");
        }
        Label { x: 10; anchors.verticalCenter: parent.verticalCenter; text: I18n.tr("Más opciones de energía"); color: Theme.textMuted }
    }
}

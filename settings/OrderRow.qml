import QtQuick
import qs.components
import qs.config

// Elemento de una lista ordenable, con flechas para moverlo.
Item {
    id: root

    property string icon: ""
    property string title: ""
    property bool canUp: true
    property bool canDown: true
    property bool movable: true
    default property alias control: holder.data

    signal moved(int delta)

    width: parent ? parent.width : 0
    height: 48

    Symbol { x: 16; anchors.verticalCenter: parent.verticalCenter; text: root.icon }
    Label { x: 50; anchors.verticalCenter: parent.verticalCenter; text: root.title; font.pixelSize: Theme.fontSize + 1 }

    Row {
        id: arrows
        visible: root.movable
        anchors.verticalCenter: parent.verticalCenter
        x: holder.x - width - 10
        Repeater {
            model: [-1, 1]
            Pressable {
                required property int modelData
                width: 30
                height: 30
                enabled: modelData < 0 ? root.canUp : root.canDown
                opacity: enabled ? 1 : 0.3
                onClicked: root.moved(modelData)
                Symbol { anchors.centerIn: parent; text: parent.modelData < 0 ? "keyboard_arrow_up" : "keyboard_arrow_down" }
            }
        }
    }
    Item {
        id: holder
        width: childrenRect.width
        height: childrenRect.height
        x: parent.width - width - 16
        anchors.verticalCenter: parent.verticalCenter
    }
}

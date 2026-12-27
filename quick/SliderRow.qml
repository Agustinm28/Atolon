import QtQuick
import qs.components
import qs.config

// Nivel con ícono, nombre y porcentaje, y un botón opcional para ver más.
Item {
    id: root

    property alias value: level.value
    property alias dimmed: level.dimmed
    property alias wheel: level.wheel
    property alias icon: level.icon
    property alias title: level.title
    property alias iconEnabled: level.iconEnabled
    property bool expandable: false

    signal moved(real value)
    signal iconClicked
    signal expanded

    implicitHeight: 48

    LevelBar {
        id: level
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - (root.expandable ? 44 : 0)
        onMoved: v => root.moved(v)
        onIconClicked: root.iconClicked()
    }
    Pressable {
        visible: root.expandable
        anchors.verticalCenter: parent.verticalCenter
        x: parent.width - width
        width: 36
        height: 40
        filled: true
        onClicked: root.expanded()
        Symbol { anchors.centerIn: parent; text: "chevron_right" }
    }
}

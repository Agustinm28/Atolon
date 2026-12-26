import QtQuick
import qs.components
import qs.config

// Botón del panel. Con `expandable`, la mitad derecha abre el detalle.
Item {
    id: root

    property string icon: ""
    property string label: ""
    property bool active: false
    property bool expandable: false
    readonly property color ink: active ? Theme.accentText : Theme.text

    signal toggled
    signal expanded

    implicitHeight: 76

    Rectangle {
        id: box
        width: parent.width
        height: 48
        radius: Theme.radiusSmall
        color: root.active ? Theme.accent : Theme.surface
        border.width: root.active ? 0 : 1
        border.color: Theme.border
        Behavior on color { ColorAnimation { duration: Theme.animation / 2 } }

        Pressable {
            width: root.expandable ? parent.width / 2 : parent.width
            height: parent.height
            onClicked: root.toggled()
            Symbol { anchors.centerIn: parent; text: root.icon; color: root.ink }
        }
        Rectangle {
            visible: root.expandable
            x: parent.width / 2
            width: 1
            height: parent.height
            color: root.active ? Qt.rgba(0, 0, 0, 0.15) : Theme.border
        }
        Pressable {
            visible: root.expandable
            x: parent.width / 2
            width: parent.width / 2
            height: parent.height
            onClicked: root.expanded()
            Symbol { anchors.centerIn: parent; text: "chevron_right"; color: root.ink }
        }
    }
    Label {
        y: box.height + 6
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.label
    }
}

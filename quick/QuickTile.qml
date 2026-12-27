import QtQuick
import qs.components
import qs.config

// Tarjeta del panel: el ícono se enciende con el acento y el nombre va al lado.
// Con `expandable`, la flecha abre el detalle.
Item {
    id: root

    property string icon: ""
    property string label: ""
    property bool active: false
    property bool expandable: false

    signal toggled
    signal expanded

    implicitHeight: 52

    Pressable {
        anchors.fill: parent
        filled: true
        highlighted: root.active
        border.width: Theme.borderWidth
        border.color: root.active && Theme.tint > 0 ? "transparent" : Theme.border
        onClicked: root.toggled()
    }
    Rectangle {
        id: badge
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: Math.min(18, Theme.radiusSmall)
        color: root.active ? Theme.accent : Theme.surfaceHover
        Behavior on color { ColorAnimation { duration: Theme.animation / 2 } }
        Symbol { anchors.centerIn: parent; text: root.icon; color: root.active ? Theme.accentText : Theme.text }
    }
    Label {
        x: badge.x + badge.width + 10
        width: (root.expandable ? more.x : parent.width - 8) - x
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        font.weight: root.active ? Font.DemiBold : Font.Normal
        wrapMode: Text.Wrap
        maximumLineCount: 2
    }
    Pressable {
        id: more
        visible: root.expandable
        x: parent.width - width - 4
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: 44
        onClicked: root.expanded()
        Symbol { anchors.centerIn: parent; text: "chevron_right"; color: Theme.textMuted }
    }
}

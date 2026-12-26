import QtQuick
import qs.config

// Área interactiva con los estados de hover y pulsación del tema.
Rectangle {
    id: root

    property bool filled: false
    property bool highlighted: false
    readonly property alias hovered: mouse.containsMouse
    property alias acceptedButtons: mouse.acceptedButtons

    signal clicked(var event)

    radius: Theme.radiusSmall
    color: mouse.pressed ? Theme.surfacePressed
        : mouse.containsMouse ? Theme.surfaceHover
        : filled || highlighted ? Theme.surface : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animation / 2 }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: event => root.clicked(event)
    }
}

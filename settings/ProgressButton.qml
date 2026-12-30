import QtQuick
import qs.config

// Botón que se va llenando mientras trabaja.
ActionButton {
    id: root

    property bool running: false
    property real progress: 0

    enabled: !running
    opacity: 1

    Rectangle {
        height: parent.height
        width: root.running ? Math.max(height, parent.width * Math.min(1, root.progress)) : 0
        visible: root.running
        radius: Theme.radiusSmall
        color: Qt.alpha(Theme.accent, 0.35)
        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    }
}

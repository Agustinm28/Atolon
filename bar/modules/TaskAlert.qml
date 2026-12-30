import QtQuick
import qs.components
import qs.config

// Marca la app que pide atención: fondo y borde del color de aviso.
Rectangle {
    id: root

    radius: Theme.radiusSmall
    color: Qt.rgba(Theme.attention.r, Theme.attention.g, Theme.attention.b, 0.22)
    border.width: 2
    border.color: Theme.attention

    // Late unas veces para que se vea y queda quieta: animarla siempre gastaría de más.
    SequentialAnimation on opacity {
        running: root.visible && Theme.animation > 0
        loops: 4
        NumberAnimation { to: 0.25; duration: 450; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1; duration: 450; easing.type: Easing.InOutSine }
    }
}

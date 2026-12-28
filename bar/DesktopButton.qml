import QtQuick
import qs.config
import qs.platform.kde
import qs.services

// Línea al final de la barra que muestra el escritorio; otro clic devuelve las
// ventanas. El área llega hasta el borde, para acertarle sin apuntar.
MouseArea {
    id: root

    required property var bar

    hoverEnabled: true
    onClicked: {
        ShellState.closeAll();
        Desktop.toggleDesktop();
    }

    Rectangle {
        readonly property real long: Math.round(root.bar.cell * (root.pressed ? 0.35 : root.containsMouse ? 0.6 : 0.4))
        anchors.centerIn: parent
        width: root.bar.vertical ? long : 3
        height: root.bar.vertical ? 3 : long
        radius: 1.5
        color: root.containsMouse ? Theme.accent : Theme.textMuted
        opacity: root.containsMouse ? 1 : 0.6

        Behavior on width { NumberAnimation { duration: Theme.animation / 2; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: Theme.animation / 2; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: Theme.animation / 2 } }
        Behavior on opacity { NumberAnimation { duration: Theme.animation / 2 } }
    }
}

import QtQuick
import qs.config
import qs.platform.kde
import qs.services

// Línea al final de la barra que minimiza todas las ventanas; otro clic las devuelve. El área llega hasta el borde, para acertarle sin apuntar.
MouseArea {
    id: root

    required property var bar

    hoverEnabled: true
    onClicked: {
        ShellState.closeAll();
        OpenWindows.toggle();
    }

    Rectangle {
        readonly property real long: Math.round(root.bar.cell * (root.pressed ? 0.35 : root.containsMouse ? 0.6 : 0.4))
        readonly property real shift: root.bar.margin / 2 * (["right", "bottom"].includes(root.bar.position) ? -1 : 1)
        anchors {
            centerIn: parent
            horizontalCenterOffset: root.bar.vertical ? shift : 0
            verticalCenterOffset: root.bar.vertical ? 0 : shift
        }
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

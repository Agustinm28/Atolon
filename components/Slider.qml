import QtQuick
import qs.config

// Control deslizante fino, para las opciones.
SliderBase {
    id: root

    readonly property color ink: dimmed ? Theme.textMuted : Theme.accent

    implicitHeight: 32

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        x: root.inset
        width: parent.width - root.inset * 2
        height: 6
        radius: 3
        color: Theme.surfaceHover

        Rectangle {
            width: parent.width * root.shown
            height: parent.height
            radius: parent.radius
            color: root.ink
        }
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: track.x + track.width * root.shown - width / 2
        width: 18
        height: 18
        radius: 9
        color: Qt.rgba(Theme.popup.r, Theme.popup.g, Theme.popup.b, 1)
        border.width: 1
        border.color: Theme.border

        Rectangle {
            property real size: root.pressed ? 8 : root.hovered ? 12 : 10
            anchors.centerIn: parent
            width: size
            height: size
            radius: size / 2
            color: root.ink
            Behavior on size { NumberAnimation { duration: Theme.animation / 2 } }
        }
    }
}

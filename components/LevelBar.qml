import QtQuick
import qs.config

// Control deslizante grueso que se llena, con ícono, nombre y porcentaje
// adentro. El ícono es un botón aparte cuando `iconEnabled` está activo.
SliderBase {
    id: root

    property string icon: ""
    property string title: ""
    property bool iconEnabled: false
    readonly property real corner: Math.min(height / 2, Theme.radius)

    signal iconClicked

    implicitHeight: 40
    inset: height / 2

    // El mismo contenido dos veces: sobre el fondo y, recortado, sobre el relleno.
    component Face: Item {
        id: content
        property color ink
        property color soft
        width: root.width
        height: root.height
        Symbol {
            x: (content.height - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            color: content.ink
        }
        Label {
            x: content.height + 2
            width: percent.x - x - 8
            anchors.verticalCenter: parent.verticalCenter
            text: root.title
            color: content.soft
        }
        Label {
            id: percent
            x: content.width - width - 14
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(root.shown * 100) + I18n.tr(" %")
            color: content.ink
            font.weight: Font.DemiBold
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: root.hovered ? Theme.surfaceHover : Theme.surface
        border.width: 1
        border.color: Theme.border
        Behavior on color { ColorAnimation { duration: Theme.animation / 2 } }
    }
    Face { ink: Theme.text; soft: Theme.textMuted }

    Item {
        id: level
        // En cero queda un cuadrado del alto de la barra, que contiene el ícono.
        width: root.height + (root.width - root.height) * root.shown
        height: root.height
        clip: true
        Behavior on width {
            enabled: !root.pressed
            NumberAnimation { duration: Theme.animation / 2; easing.type: Easing.OutCubic }
        }

        Rectangle {
            anchors.fill: parent
            radius: root.corner
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: root.dimmed ? Theme.surfaceHover : Theme.accent }
                GradientStop { position: 1; color: root.dimmed ? Theme.surfaceHover : Qt.lighter(Theme.accent, 1.12) }
            }
        }
        Face {
            ink: root.dimmed ? Theme.textMuted : Theme.accentText
            soft: ink
        }
    }

    // Va encima del área de arrastre.
    MouseArea {
        parent: root
        z: 1
        visible: root.iconEnabled
        width: root.height
        height: root.height
        cursorShape: Qt.PointingHandCursor
        onClicked: root.iconClicked()
        onWheel: event => event.accepted = false
    }
}

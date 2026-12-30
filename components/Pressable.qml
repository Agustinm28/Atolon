import QtQuick
import qs.config

// Área interactiva con los estados de hover y pulsación del tema.
Rectangle {
    id: root

    property bool filled: false
    property bool highlighted: false
    // Tiene encima algo arrastrado desde otra app, que no cuenta como puntero.
    property bool carried: false
    readonly property alias hovered: mouse.containsMouse
    property alias acceptedButtons: mouse.acceptedButtons

    // Con un destino de arrastre, soltarlo emite `dropped` en lugar de `clicked`.
    property Item dragTarget: null
    readonly property bool dragging: mouse.drag.active
    // Al arrastrar, sigue al puntero también fuera de la ventana.
    readonly property point pointer: Qt.point(mouse.mouseX, mouse.mouseY)
    // Dónde se apretó: el arrastre empieza unos píxeles después.
    property point pressedAt

    signal clicked(var event)
    signal dropped
    signal dragCanceled

    radius: Theme.radiusSmall
    color: mouse.pressed ? Theme.surfacePressed
        : mouse.containsMouse || carried ? (highlighted && Theme.tint > 0 ? Qt.tint(Theme.selected, Theme.surface) : Theme.surfaceHover)
        : highlighted ? Theme.selected : filled ? Theme.surface : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animation / 2 }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        // Lo que no se puede usar, como la línea de un menú, no se resalta.
        hoverEnabled: root.enabled
        drag.target: root.dragTarget
        drag.threshold: 8
        preventStealing: root.dragTarget !== null

        property bool moved: false
        onPressed: event => {
            moved = false;
            root.pressedAt = Qt.point(event.x, event.y);
        }
        drag.onActiveChanged: if (drag.active) moved = true
        onCanceled: if (moved) root.dragCanceled()
        onReleased: if (moved) root.dropped()
        onClicked: event => { if (!moved) root.clicked(event); }
    }
}

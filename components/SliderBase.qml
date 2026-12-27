import QtQuick
import qs.config

// Lógica de un control deslizante de 0 a 1; el aspecto lo pone quien lo usa.
// Emite `moved` y muestra el valor arrastrado hasta que `value` refleje el
// cambio, para que no salte al soltarlo.
Item {
    id: root

    property real value: 0
    property bool dimmed: false
    property real step: 0.05
    property real held: -1
    // Desactivado, la rueda sigue de largo y desplaza la página.
    property bool wheel: true
    // Distancia de cada borde a la que quedan el 0 y el 1.
    property real inset: 9
    readonly property real shown: Math.max(0, Math.min(1, held >= 0 ? held : value))
    readonly property alias pressed: mouse.pressed
    readonly property alias hovered: mouse.containsMouse
    default property alias face: face.data

    signal moved(real value)

    function push(v: real): void {
        held = Math.max(0, Math.min(1, v));
        moved(held);
        if (!mouse.pressed)
            release.restart();
    }

    onValueChanged: if (!mouse.pressed) held = -1

    Timer { id: release; interval: 400; onTriggered: root.held = -1 }

    Item { id: face; anchors.fill: parent }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        function at(x: real): real { return (x - root.inset) / (width - root.inset * 2); }
        onPressed: event => root.push(at(event.x))
        onPositionChanged: event => { if (pressed) root.push(at(event.x)); }
        onReleased: release.restart()
        onWheel: event => {
            if (!root.wheel) {
                event.accepted = false;
                return;
            }
            root.push(root.shown + (event.angleDelta.y > 0 ? root.step : -root.step));
        }
    }
}

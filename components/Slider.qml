import QtQuick
import qs.config

// Control deslizante de 0 a 1. Emite `moved` y muestra el valor arrastrado
// hasta que `value` refleje el cambio, para que no salte al soltarlo.
Item {
    id: root

    property real value: 0
    property bool dimmed: false
    property real step: 0.05
    property real held: -1
    // Desactivado, la rueda sigue de largo y desplaza la página.
    property bool wheel: true
    readonly property real shown: Math.max(0, Math.min(1, held >= 0 ? held : value))

    signal moved(real value)

    function push(v: real): void {
        held = Math.max(0, Math.min(1, v));
        moved(held);
        if (!mouse.pressed)
            release.restart();
    }

    implicitHeight: 32
    onValueChanged: if (!mouse.pressed) held = -1

    Timer { id: release; interval: 400; onTriggered: root.held = -1 }

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        x: 9
        width: parent.width - 18
        height: 4
        radius: 2
        color: Theme.surfaceHover

        Rectangle {
            width: parent.width * root.shown
            height: parent.height
            radius: parent.radius
            color: root.dimmed ? Theme.textMuted : Theme.accent
        }
    }
    Rectangle {
        property real size: mouse.pressed || mouse.containsMouse ? 18 : 14
        anchors.verticalCenter: parent.verticalCenter
        x: track.x + track.width * root.shown - width / 2
        width: size
        height: size
        radius: size / 2
        color: root.dimmed ? Theme.textMuted : Theme.accent
        Behavior on size { NumberAnimation { duration: Theme.animation / 2 } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        function at(x: real): real { return (x - track.x) / track.width; }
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

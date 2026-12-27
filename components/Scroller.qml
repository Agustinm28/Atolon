import QtQuick
import qs.config

// Rueda y barra de desplazamiento de un Flickable. Se declara dentro de él y se
// dibuja sobre su contenedor, así que puede quedar por fuera de la lista.
Item {
    id: root

    required property Flickable view
    // Distancia entre la barra y el borde derecho; negativa: por fuera.
    property real inset: 0
    property Item host: view.parent

    readonly property real first: view.originY - view.topMargin
    readonly property real last: Math.max(first, view.originY + view.contentHeight + view.bottomMargin - view.height)
    readonly property bool needed: last - first > 1
    readonly property real ratio: needed ? Math.max(0, Math.min(1, (view.contentY - first) / (last - first))) : 0

    signal scrolled

    function jump(y: real): void {
        glide.stop();
        view.contentY = Math.max(first, Math.min(last, y));
        scrolled();
    }
    // Acumula los pasos seguidos de la rueda en un solo movimiento, que se
    // acelera al girarla rápido para recorrer listas largas.
    function glideBy(distance: real): void {
        const pending = glide.running ? glide.to - view.contentY : 0;
        const from = view.contentY + pending;
        if (pending * distance > 0)
            distance *= Math.min(2.5, 1 + Math.abs(pending) / view.height);
        glide.stop();
        view.cancelFlick();
        glide.to = Math.max(first, Math.min(last, from + distance));
        glide.start();
        scrolled();
    }

    parent: host
    z: 5
    visible: view.visible && needed
    x: (host === view ? 0 : view.x) + view.width - width - inset
    y: host === view ? 0 : view.y
    width: 12
    height: view.height

    NumberAnimation {
        id: glide
        target: root.view
        property: "contentY"
        duration: 140
        easing.type: Easing.OutCubic
        // El alto de una lista larga es una estimación que cambia al avanzar.
        onFinished: root.view.returnToBounds()
    }

    WheelHandler {
        parent: root.view
        target: null
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (!root.needed) {
                event.accepted = false;
                return;
            }
            // El panel táctil informa píxeles; la rueda, fracciones de vuelta,
            // que en los mouse de alta resolución llegan en pasos muy chicos.
            if (event.device.type === PointerDevice.TouchPad && event.pixelDelta.y !== 0)
                root.jump(root.view.contentY - event.pixelDelta.y * Config.scroll.speed);
            else
                root.glideBy(-event.angleDelta.y / 120 * Config.scroll.step * Config.scroll.speed);
        }
    }

    Rectangle {
        id: thumb
        readonly property bool active: mouse.containsMouse || mouse.pressed
        x: parent.width - width - 2
        y: (parent.height - height) * root.ratio
        width: active ? 8 : 4
        height: Math.max(32, parent.height * Math.min(1, root.view.height / Math.max(1, root.view.contentHeight)))
        radius: width / 2
        color: Theme.textMuted
        opacity: mouse.pressed ? 1 : active ? 0.8 : 0.45
        Behavior on width { NumberAnimation { duration: Theme.animation / 2 } }
        Behavior on opacity { NumberAnimation { duration: Theme.animation / 2 } }
    }
    MouseArea {
        id: mouse
        property real grip: 0
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        function follow(y: real): void {
            const room = height - thumb.height;
            if (room > 0)
                root.jump(root.first + (y - grip) / room * (root.last - root.first));
        }
        // Fuera del indicador, salta directo a ese punto.
        onPressed: event => {
            const on = event.y >= thumb.y && event.y <= thumb.y + thumb.height;
            grip = on ? event.y - thumb.y : thumb.height / 2;
            if (!on)
                follow(event.y);
        }
        onPositionChanged: event => { if (pressed) follow(event.y); }
    }
}

import QtQuick
import qs.components
import qs.config

// Elemento de una lista ordenable, con flechas para moverlo. Con `draggable`,
// también se arrastra: quien la usa decide dónde queda.
Item {
    id: root

    property string icon: ""
    property string title: ""
    property bool canUp: true
    property bool canDown: true
    property bool movable: true
    property bool draggable: false
    readonly property bool dragging: grab.dragging
    default property alias control: holder.data

    signal moved(int delta)
    // Puntos: dónde se agarró, en la fila, y dónde está el puntero, en la ventana.
    signal grabbed(point at)
    signal dragged(point at)
    signal released
    signal canceled

    width: parent ? parent.width : 0
    height: 48

    opacity: dragging ? 0.35 : 1

    MouseArea {
        id: grab
        property bool dragging: false
        property point from
        anchors.fill: parent
        enabled: root.draggable
        // La lista no se queda con el movimiento.
        preventStealing: true
        cursorShape: dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: event => from = Qt.point(event.x, event.y)
        onPositionChanged: event => {
            if (!dragging && Math.abs(event.x - from.x) + Math.abs(event.y - from.y) >= 8) {
                dragging = true;
                root.grabbed(from);
            }
            if (dragging)
                root.dragged(mapToItem(null, event.x, event.y));
        }
        onReleased: {
            if (dragging)
                root.released();
            dragging = false;
        }
        onCanceled: {
            if (dragging)
                root.canceled();
            dragging = false;
        }
    }
    Symbol { visible: root.draggable; x: 12; anchors.verticalCenter: parent.verticalCenter; text: "drag_indicator"; font.pixelSize: 18; color: Theme.textMuted }
    Symbol { id: symbol; x: root.draggable ? 40 : 16; anchors.verticalCenter: parent.verticalCenter; text: root.icon }
    Label { x: symbol.x + 34; anchors.verticalCenter: parent.verticalCenter; width: (root.movable ? arrows.x : holder.x) - x - 8; text: root.title; font.pixelSize: Theme.fontSize + 1 }

    Row {
        id: arrows
        visible: root.movable
        anchors.verticalCenter: parent.verticalCenter
        x: holder.x - width - 10
        Repeater {
            model: [-1, 1]
            Pressable {
                required property int modelData
                width: 30
                height: 30
                enabled: modelData < 0 ? root.canUp : root.canDown
                opacity: enabled ? 1 : 0.3
                onClicked: root.moved(modelData)
                Symbol { anchors.centerIn: parent; text: parent.modelData < 0 ? "keyboard_arrow_up" : "keyboard_arrow_down" }
            }
        }
    }
    Item {
        id: holder
        width: childrenRect.width
        height: childrenRect.height
        x: parent.width - width - 16
        anchors.verticalCenter: parent.verticalCenter
    }
}

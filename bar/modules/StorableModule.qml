import QtQuick
import qs.components

// Módulo de la barra que se puede arrastrar al drawer de la bandeja.
Pressable {
    id: root

    required property var bar
    required property string module
    readonly property var area: bar?.trayArea ?? null

    dragTarget: area ? handle : null
    Item { id: handle }
    opacity: area && area.dragged === root ? 0.35 : 1

    onDraggingChanged: if (dragging) area?.drag(root, true)
    onPointerChanged: area?.track(root)
    onDropped: area?.drop(root, true)
    onDragCanceled: area?.drop(root, false)
    Component.onDestruction: area?.drop(root, false)
}

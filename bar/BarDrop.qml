import QtQuick

// Recibe lo que se arrastra desde otra app. Mientras está encima, la barra queda a la vista.
DropArea {
    id: root

    required property var bar
    // Solo se pueden soltar archivos y enlaces, y donde sirvan de algo; lo demás pasa de
    // largo, pero también trae ventanas al frente.
    property bool takesFiles: false
    signal filesDropped(var urls)

    // Siempre una copia: con «mover», la app de origen podría borrar el archivo.
    function answer(event: var): void {
        event.accept(takesFiles && event.hasUrls ? Qt.CopyAction : Qt.IgnoreAction);
    }
    onEntered: drag => answer(drag)
    onPositionChanged: drag => answer(drag)
    onDropped: drop => {
        if (!takesFiles || !drop.hasUrls) {
            drop.accepted = false;
            return;
        }
        drop.accept(Qt.CopyAction);
        // Después: abrir la app cambia los íconos, y quitar este mientras Qt entrega lo
        // soltado cierra la barra con un fallo.
        const urls = Array.from(drop.urls);
        Qt.callLater(() => root.filesDropped(urls));
    }

    property bool holding: false
    onContainsDragChanged: {
        if (containsDrag === holding)
            return;
        holding = containsDrag;
        bar.holds += holding ? 1 : -1;
    }
    Component.onDestruction: if (holding && bar) bar.holds -= 1
}

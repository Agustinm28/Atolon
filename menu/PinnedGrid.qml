import QtQuick
import qs.components
import qs.config
import qs.services

// Fijados con arrastre: soltar entre dos elementos reordena y soltar encima
// de uno crea una carpeta o agrega la app a la que ya existe.
Item {
    id: root

    required property int columns
    required property real cellWidth
    readonly property int cellHeight: 92

    // Destino del arrastre: { slot, merge } o null.
    property var target: null

    signal openFolder(int index, Item item)
    signal launch(var entry)
    signal menuRequested(var entry, Item item, real x, real y)

    implicitHeight: Math.ceil(Pins.shown.length / columns) * cellHeight

    function locate(from: int, x: real, y: real): var {
        const count = Pins.shown.length;
        const column = Math.max(0, Math.min(columns - 1, Math.floor(x / cellWidth)));
        const slot = Math.max(0, Math.floor(y / cellHeight)) * columns + column;
        if (slot >= count)
            return { slot: count, merge: false };
        const inside = x / cellWidth - column;
        const canMerge = slot !== from && Pins.shown[from].folder === null;
        if (canMerge && inside > 0.25 && inside < 0.75)
            return { slot, merge: true };
        return { slot: inside < 0.5 ? slot : slot + 1, merge: false };
    }

    Rectangle {
        readonly property int slot: root.target ? root.target.slot : 0
        readonly property bool merge: root.target !== null && root.target.merge
        // Al final de una fila completa, la marca se dibuja en su borde derecho.
        readonly property bool wrap: !merge && slot > 0 && slot % root.columns === 0 && slot === Pins.shown.length
        readonly property int cell: wrap ? slot - 1 : slot
        visible: root.target !== null
        x: (cell % root.columns + (wrap ? 1 : 0)) * root.cellWidth - (merge ? 0 : 1)
        y: Math.floor(cell / root.columns) * root.cellHeight
        width: merge ? root.cellWidth : 2
        height: root.cellHeight
        radius: merge ? Theme.radiusSmall : 1
        color: merge ? "transparent" : Theme.accent
        border.width: merge ? 2 : 0
        border.color: Theme.accent
    }

    Repeater {
        model: Pins.shown

        AppTile {
            id: tile
            required property var modelData
            required property int index

            function centerX(): real { return x + body.x + width / 2; }
            function centerY(): real { return y + body.y + height / 2; }
            function track(): void {
                if (dragging)
                    root.target = root.locate(index, centerX(), centerY());
            }

            x: (index % root.columns) * root.cellWidth
            y: Math.floor(index / root.columns) * root.cellHeight
            z: dragging ? 1 : 0
            width: root.cellWidth
            height: root.cellHeight
            entry: modelData.entry
            folderApps: modelData.apps
            title: entry ? entry.name : modelData.folder.name
            dragTarget: body

            Connections {
                target: tile.body
                function onXChanged() { tile.track(); }
                function onYChanged() { tile.track(); }
            }

            function reset(): void {
                body.x = 0;
                body.y = 0;
                root.target = null;
            }

            onDragCanceled: reset()
            onDropped: {
                const goal = root.locate(index, centerX(), centerY());
                const from = modelData.index;
                reset();
                if (goal.merge)
                    Pins.merge(from, Pins.shown[goal.slot].index);
                else if (goal.slot !== index && goal.slot !== index + 1)
                    Pins.move(from, goal.slot < Pins.shown.length ? Pins.shown[goal.slot].index : Pins.items.length);
            }
            onClicked: event => {
                if (event.button === Qt.RightButton) {
                    if (entry)
                        root.menuRequested(entry, tile, event.x, event.y);
                } else if (entry) {
                    root.launch(entry);
                } else {
                    root.openFolder(modelData.index, tile);
                }
            }
        }
    }
}

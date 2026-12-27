import QtQuick
import qs.components
import qs.config
import qs.services

// Carpeta abierta como panel flotante sobre el menú. Arrastrar una app la
// reordena; soltarla afuera la saca de la carpeta.
Item {
    id: root

    required property int folder
    // Centro del ícono que la abrió, para aparecer sobre él.
    required property point origin
    required property int maxColumns
    readonly property var data_: Pins.shown.find(i => i.index === folder && i.folder) ?? null
    readonly property var apps: data_ ? data_.apps : []

    readonly property int cellWidth: 98
    readonly property int cellHeight: 92
    readonly property int columns: Math.max(3, Math.min(maxColumns, apps.length > 16 ? 6 : 4, apps.length))

    // Destino del arrastre: { slot } o { out: true }; null si no hay.
    property var target: null

    signal closed
    // Devuelve el foco al buscador.
    signal released
    signal launch(var entry)
    signal menuRequested(var entry, Item item, real x, real y)

    // La carpeta se deshizo al quedarse con una sola app.
    onData_Changed: if (!data_) Qt.callLater(closed)

    function close(): void {
        // Al perder el foco se guarda el nombre que se estaba editando.
        released();
        closed();
    }

    Rectangle {
        id: veil
        // Sobre un tema claro alcanza con menos sombra.
        readonly property real shade: Theme.luma(Theme.text) > 0.5 ? 0.28 : 0.12
        anchors.fill: parent
        radius: Theme.radius
        color: "#000000"
        opacity: shade
        NumberAnimation on opacity { from: 0; to: veil.shade; duration: Theme.animation }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        onPressed: root.close()
        onWheel: event => event.accepted = true
    }

    Surface {
        id: card
        readonly property int margin: 12
        width: root.columns * root.cellWidth + margin * 2
        height: grid.y + grid.height + margin
        x: Math.round(Math.max(12, Math.min(root.width - width - 12, root.origin.x - width / 2)))
        y: Math.round(Math.max(12, Math.min(root.height - height - 12, root.origin.y - height / 2)))
        color: Qt.rgba(Theme.popup.r, Theme.popup.g, Theme.popup.b, 1)

        transform: Scale {
            id: zoom
            origin.x: root.origin.x - card.x
            origin.y: root.origin.y - card.y
            yScale: xScale
        }
        ParallelAnimation {
            running: true
            NumberAnimation { target: zoom; property: "xScale"; from: 0.85; to: 1; duration: Theme.animation; easing.type: Easing.OutCubic }
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: Theme.animation / 2 }
        }

        // Los clics en zonas vacías no la cierran.
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: root.released() }

        Rectangle {
            x: card.margin
            y: card.margin
            width: parent.width - card.margin * 2
            height: 36
            radius: Theme.radiusSmall
            color: name.activeFocus ? Theme.surface : over.hovered ? Theme.surfaceHover : "transparent"
            HoverHandler { id: over; cursorShape: Qt.IBeamCursor }

            TextInput {
                id: name
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment: TextInput.AlignHCenter
                text: root.data_ ? root.data_.folder.name : ""
                color: Theme.text
                selectionColor: Theme.accent
                selectByMouse: true
                clip: true
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 3
                font.weight: Font.DemiBold
                onEditingFinished: Pins.rename(root.folder, text)
                onAccepted: root.released()
                Keys.onEscapePressed: {
                    text = root.data_ ? root.data_.folder.name : "";
                    root.released();
                }
            }
        }

        Flickable {
            id: grid
            x: card.margin
            y: card.margin + 36 + 6
            width: root.columns * root.cellWidth
            height: Math.min(contentHeight, root.height - 24 - y - card.margin)
            contentHeight: Math.ceil(root.apps.length / root.columns) * root.cellHeight
            // Sin recorte, la app se ve también mientras se la arrastra afuera.
            clip: scroller.needed
            boundsBehavior: Flickable.StopAtBounds

            Scroller { id: scroller; view: grid; inset: -10 }

            Rectangle {
                readonly property int slot: root.target ? root.target.slot ?? 0 : 0
                // Al final de una fila completa, la marca va en su borde derecho.
                readonly property bool wrap: slot > 0 && slot % root.columns === 0 && slot === root.apps.length
                readonly property int cell: wrap ? slot - 1 : slot
                visible: root.target !== null && !root.target.out
                x: (cell % root.columns + (wrap ? 1 : 0)) * root.cellWidth - 1
                y: Math.floor(cell / root.columns) * root.cellHeight + 6
                width: 2
                height: root.cellHeight - 12
                radius: 1
                color: Theme.accent
            }

            Repeater {
                model: root.apps

                AppTile {
                    id: tile
                    required property var modelData
                    required property int index

                    function locate(): var {
                        const at = body.mapToItem(card, body.width / 2, body.height / 2);
                        if (at.x < 0 || at.y < 0 || at.x > card.width || at.y > card.height)
                            return { out: true };
                        const cx = x + body.x + width / 2;
                        const cy = y + body.y + height / 2;
                        const column = Math.max(0, Math.min(root.columns - 1, Math.floor(cx / root.cellWidth)));
                        const cell = Math.max(0, Math.floor(cy / root.cellHeight)) * root.columns + column;
                        const after = cx / root.cellWidth - column >= 0.5 ? 1 : 0;
                        return { slot: Math.min(root.apps.length, cell + after) };
                    }
                    function track(): void {
                        if (dragging)
                            root.target = locate();
                    }
                    function reset(): void {
                        body.x = 0;
                        body.y = 0;
                        root.target = null;
                    }

                    x: (index % root.columns) * root.cellWidth
                    y: Math.floor(index / root.columns) * root.cellHeight
                    z: dragging ? 1 : 0
                    width: root.cellWidth
                    height: root.cellHeight
                    entry: modelData
                    dragTarget: body

                    Connections {
                        target: tile.body
                        function onXChanged() { tile.track(); }
                        function onYChanged() { tile.track(); }
                    }

                    onDragCanceled: reset()
                    onDropped: {
                        const goal = locate();
                        const id = entry.id;
                        reset();
                        if (goal.out)
                            Pins.takeOut(root.folder, id);
                        else if (goal.slot !== index && goal.slot !== index + 1)
                            Pins.moveInside(root.folder, id, goal.slot < root.apps.length ? root.apps[goal.slot].id : "");
                    }
                    onClicked: event => {
                        if (event.button === Qt.RightButton)
                            root.menuRequested(entry, tile, event.x, event.y);
                        else
                            root.launch(entry);
                    }
                }
            }
        }
    }
}

import QtQuick
import qs.components

// Columna que se desplaza si no entra. Le deja lugar propio a la barra de
// desplazamiento para que no toque las filas.
Flickable {
    id: root

    property real maxHeight: 400
    default property alias items: column.data
    readonly property alias scrolls: scroller.needed

    height: Math.min(contentHeight, maxHeight)
    contentHeight: column.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Scroller { id: scroller; view: root; host: root }
    Column { id: column; width: root.width - (scroller.needed ? 16 : 0) }
}

import QtQuick
import Quickshell
import qs.services

// Zona de la barra que un panel de pantalla completa deja libre, para que un
// solo clic en ella cierre ese panel y abra otro.
Region {
    id: root

    required property string screenName
    readonly property var bar: ShellState.bars[screenName] ?? null

    component Part: Region {
        required property int index
        readonly property rect area: root.bar ? root.bar.hitArea(index) : Qt.rect(0, 0, 0, 0)
        x: area.x
        y: area.y
        width: area.width
        height: area.height
    }

    intersection: Intersection.Subtract

    Part { index: 0 }
    Part { index: 1 }
    Part { index: 2 }
}

import QtQuick
import qs.config

// Lugar de las tareas en la barra. La lista es más grande que ese lugar para que sus
// botones respondan hasta el borde aunque no entren todos y se recorte.
Item {
    id: root

    required property var bar
    property real maxExtent: 10000
    property real before: BarMetrics.gap / 2
    property real after: BarMetrics.gap / 2
    readonly property var reach: bar.reach(0, 0)

    implicitWidth: list.implicitWidth
    implicitHeight: list.implicitHeight

    Tasks {
        id: list
        anchors {
            fill: parent
            leftMargin: -root.reach.left
            topMargin: -root.reach.top
            rightMargin: -root.reach.right
            bottomMargin: -root.reach.bottom
        }
        bar: root.bar
        maxExtent: root.maxExtent
        before: root.before
        after: root.after
        inset: root.bar.vertical ? root.reach.left : root.reach.top
    }
}

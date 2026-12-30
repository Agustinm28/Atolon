import QtQuick
import qs.components
import qs.config

// Bloque de opciones con título.
Column {
    id: root

    property string title: ""
    default property alias content: rows.data
    // El recuadro, sin el título.
    readonly property alias panel: panel

    width: parent ? parent.width : 0
    spacing: 8

    Label {
        visible: root.title !== ""
        text: root.title
        color: Theme.textMuted
        font.weight: Font.DemiBold
    }
    Rectangle {
        id: panel
        width: parent.width
        height: rows.height + 8
        radius: Theme.radius
        color: Theme.surface
        border.width: Theme.borderWidth
        border.color: Theme.border

        Column { id: rows; y: 4; width: parent.width }
    }
}

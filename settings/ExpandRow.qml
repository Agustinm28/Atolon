import QtQuick
import qs.components
import qs.config

// Fila con ícono que se despliega; `trailing` va a la derecha del título.
Column {
    id: root

    property string icon: ""
    property string title: ""
    property string note: ""
    property bool active: false
    property bool open: false
    property alias trailing: side.data
    default property alias content: body.data

    width: parent ? parent.width : 0

    Item {
        width: parent.width
        height: 56
        Pressable {
            anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
            onClicked: root.open = !root.open
        }
        Symbol { x: 16; anchors.verticalCenter: parent.verticalCenter; text: root.icon; color: root.active ? Theme.accent : Theme.text }
        Column {
            x: 50
            width: side.x - x - 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Label { width: parent.width; text: root.title; font.pixelSize: Theme.fontSize + 1 }
            Label { width: parent.width; visible: text !== ""; text: root.note; color: Theme.textMuted }
        }
        Row {
            id: side
            x: arrow.x - width - 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
        }
        Symbol { id: arrow; x: parent.width - width - 14; anchors.verticalCenter: parent.verticalCenter; text: root.open ? "expand_less" : "expand_more" }
    }
    Column { id: body; visible: root.open; width: parent.width; bottomPadding: 8 }
}

import QtQuick
import qs.components
import qs.config

// Fila de opción: título y descripción a la izquierda, control a la derecha.
Item {
    id: root

    property string title: ""
    property string note: ""
    property real minimumHeight: 52
    default property alias control: holder.data

    width: parent ? parent.width : 0
    height: Math.max(minimumHeight, Math.max(texts.height, holder.childrenRect.height) + 20)

    Column {
        id: texts
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        width: holder.x - x - 16
        spacing: 2
        Label { width: parent.width; text: root.title; font.pixelSize: Theme.fontSize + 1 }
        Label { width: parent.width; visible: text !== ""; text: root.note; color: Theme.textMuted; wrapMode: Text.Wrap; maximumLineCount: 4 }
    }
    Item {
        id: holder
        width: childrenRect.width
        height: childrenRect.height
        x: parent.width - width - 16
        anchors.verticalCenter: parent.verticalCenter
    }
}

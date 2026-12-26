import QtQuick
import qs.config

// Lista de acciones: [{ text, icon?, run }].
Column {
    id: root

    property var entries: []
    signal picked(var entry)

    width: 240

    Repeater {
        model: root.entries

        Pressable {
            id: entry
            required property var modelData
            width: root.width
            height: 32
            onClicked: root.picked(modelData)

            Symbol {
                id: symbol
                anchors.verticalCenter: parent.verticalCenter
                x: 10
                visible: text !== ""
                text: entry.modelData.icon ?? ""
                font.pixelSize: 18
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                x: symbol.visible ? 38 : 10
                width: parent.width - x - 10
                text: entry.modelData.text
            }
        }
    }
}

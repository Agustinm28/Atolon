import QtQuick
import qs.config

// Lista de acciones: [{ text, icon?, checked?, run }]; { separator: true } las divide.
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
            readonly property bool separator: modelData.separator === true
            width: root.width
            height: separator ? 9 : 32
            enabled: !separator

            Rectangle { visible: entry.separator; y: 4; width: parent.width; height: 1; color: Theme.border }
            Symbol {
                visible: entry.modelData.checked === true
                anchors.verticalCenter: parent.verticalCenter
                x: parent.width - width - 10
                text: "check"
                font.pixelSize: 18
                color: Theme.accent
            }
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
                width: parent.width - x - (entry.modelData.checked ? 34 : 10)
                text: entry.modelData.text ?? ""
            }
        }
    }
}

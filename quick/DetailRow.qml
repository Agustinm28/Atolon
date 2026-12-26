import QtQuick
import qs.components
import qs.config

Pressable {
    id: root

    property string icon: ""
    property string title: ""
    property string note: ""
    property string trailing: ""

    width: parent ? parent.width : 0
    height: 44

    Symbol {
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        color: root.highlighted ? Theme.accent : Theme.text
    }
    Column {
        x: 42
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - (end.visible ? 34 : 10)
        Label { width: parent.width; text: root.title }
        Label { width: parent.width; visible: text !== ""; text: root.note; color: Theme.textMuted; font.pixelSize: Theme.fontSize - 1 }
    }
    Symbol {
        id: end
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        visible: text !== ""
        text: root.trailing
        font.pixelSize: 16
        color: Theme.textMuted
    }
}

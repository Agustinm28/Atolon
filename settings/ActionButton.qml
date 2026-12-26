import QtQuick
import qs.components

Pressable {
    property alias text: label.text

    width: Math.max(90, label.implicitWidth + 32)
    height: 34
    filled: true
    opacity: enabled ? 1 : 0.5

    Label { id: label; anchors.centerIn: parent }
}

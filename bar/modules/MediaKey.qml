import QtQuick
import qs.components

// Control de reproducción de una miniatura.
Pressable {
    property string icon: ""

    width: 40
    height: 28
    opacity: enabled ? 1 : 0.4
    Symbol { anchors.centerIn: parent; text: parent.icon; font.pixelSize: 20 }
}

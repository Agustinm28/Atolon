import QtQuick
import QtQuick.Dialogs
import qs.components
import qs.config

// Color de un fondo animado. Avisa como lo guarda Wallpaper Engine: "r g b", de 0 a 1.
Option {
    id: root

    property string value: "#ffffff"
    signal picked(string value)

    Pressable {
        width: 52
        height: 28
        onClicked: {
            picker.active = true;
            picker.item.selectedColor = root.value;
            picker.item.open();
        }
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusSmall
            color: root.value
            border.width: 1
            border.color: Theme.border
        }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; cursorShape: Qt.PointingHandCursor }
    }
    Loader {
        id: picker
        active: false
        sourceComponent: ColorDialog {
            title: root.title
            onAccepted: root.picked([selectedColor.r, selectedColor.g, selectedColor.b].map(v => v.toFixed(3)).join(" "))
        }
    }
}

import QtQuick
import Quickshell
import qs.components
import qs.config

Pressable {
    id: root

    required property var bar

    filled: true
    implicitWidth: bar.vertical ? bar.cell : row.implicitWidth + 28
    implicitHeight: bar.cell
    onClicked: Quickshell.execDetached(["qdbus6", "org.kde.krunner", "/App", "display"])

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 10

        Symbol {
            anchors.verticalCenter: parent.verticalCenter
            text: "search"
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.bar.vertical
            text: "Buscar"
            font.pixelSize: Theme.fontSize + 1
        }
    }
}

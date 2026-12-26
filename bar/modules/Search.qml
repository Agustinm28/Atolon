import QtQuick
import qs.components
import qs.config
import qs.services

Pressable {
    id: root

    required property var bar

    filled: true
    implicitWidth: bar.vertical ? bar.cell : row.implicitWidth + 28
    implicitHeight: bar.cell
    onClicked: ShellState.toggleMenu(bar.screen.name)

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

import QtQuick
import qs.components
import qs.config
import qs.services

Pressable {
    id: root

    required property var bar

    filled: true
    implicitWidth: bar.vertical ? bar.cell : 4 * Math.ceil((row.implicitWidth + 28) / 4)
    implicitHeight: bar.cell
    onClicked: ShellState.toggleMenu(bar.screen.name)

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8

        Symbol {
            anchors.verticalCenter: parent.verticalCenter
            text: "search"
            font.pixelSize: BarMetrics.glyph
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.bar.vertical
            text: I18n.tr("Buscar")
            font.pixelSize: BarMetrics.text
        }
    }
}

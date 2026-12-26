import QtQuick
import qs.components
import qs.config
import qs.platform.kde
import qs.services

Pressable {
    required property var bar

    implicitWidth: bar.cell
    implicitHeight: bar.cell
    highlighted: bar.menuOpen
    onClicked: ShellState.toggleMenu(bar.screen.name)

    AppIcon {
        anchors.centerIn: parent
        width: Theme.iconSize
        height: width
        source: "start-here-kde"
    }
}

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.platform.kde

// Abre KRunner hasta que exista el menú de aplicaciones propio.
Pressable {
    required property var bar

    implicitWidth: bar.cell
    implicitHeight: bar.cell
    onClicked: Quickshell.execDetached(["qdbus6", "org.kde.krunner", "/App", "display"])

    AppIcon {
        anchors.centerIn: parent
        width: Theme.iconSize
        height: width
        source: "start-here-kde"
    }
}

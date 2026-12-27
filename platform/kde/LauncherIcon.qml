import QtQuick
import Quickshell
import org.kde.kirigami.primitives as Kirigami
import qs.components
import qs.config

// Ícono del botón de inicio: "atolon" o "symbol:<nombre>", que siguen el color de
// acento, el nombre de un ícono del sistema o una ruta.
Item {
    id: root

    property string name: Config.menu.icon
    property real size: BarMetrics.icon
    readonly property string logo: Quickshell.shellPath("assets/atolon-mark.svg")
    readonly property bool own: name === "atolon" || name === ""
    readonly property bool symbol: name.startsWith("symbol:")

    width: size
    height: size

    Symbol {
        anchors.centerIn: parent
        visible: root.symbol
        text: root.symbol ? root.name.slice(7) : ""
        color: Theme.accent
        font.pixelSize: root.size
    }
    Kirigami.Icon {
        anchors.fill: parent
        visible: !root.symbol
        animated: false
        roundToIconSize: false
        isMask: root.own
        color: Theme.accent
        source: root.symbol ? "" : root.own ? root.logo : root.name.replace(/^file:\/\//, "")
        fallback: root.logo
    }
}

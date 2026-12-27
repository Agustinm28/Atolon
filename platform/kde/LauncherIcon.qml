import QtQuick
import Quickshell
import org.kde.kirigami.primitives as Kirigami
import qs.components
import qs.config

// Ícono del botón de inicio: "atolon", "symbol:<nombre>" para un símbolo que
// sigue el color de acento, el nombre de un ícono del sistema o una ruta.
Item {
    id: root

    property string name: Config.menu.icon
    property real size: BarMetrics.icon
    readonly property string logo: Quickshell.shellPath("assets/atolon.svg")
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
        source: root.symbol ? "" : root.name === "atolon" || root.name === "" ? root.logo : root.name.replace(/^file:\/\//, "")
        fallback: root.logo
    }
}

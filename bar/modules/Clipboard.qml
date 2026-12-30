import QtQuick
import qs.components
import qs.config
import qs.services

// Botón opcional del historial del portapapeles.
StorableModule {
    id: root

    module: "clipboard"

    implicitWidth: bar.vertical ? bar.cell : BarMetrics.slot
    implicitHeight: bar.vertical ? BarMetrics.slot : bar.cell
    highlighted: ShellState.clipboardScreen === bar.screen.name
    Component.onCompleted: bar.clipboardButton = root
    Component.onDestruction: if (bar && bar.clipboardButton === root) bar.clipboardButton = null
    onClicked: ShellState.toggleClipboard(bar.screen.name)

    Symbol { anchors.centerIn: parent; text: "content_paste"; font.pixelSize: BarMetrics.glyph }
}

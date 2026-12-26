import QtQuick
import qs.components
import qs.services

// Botón opcional del historial del portapapeles.
Pressable {
    required property var bar

    implicitWidth: bar.cell
    implicitHeight: bar.cell
    highlighted: ShellState.clipboardScreen === bar.screen.name
    onClicked: ShellState.toggleClipboard(bar.screen.name)

    Symbol { anchors.centerIn: parent; text: "content_paste" }
}

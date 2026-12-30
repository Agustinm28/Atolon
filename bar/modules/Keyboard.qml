import QtQuick
import qs.components
import qs.config
import qs.platform.kde

// Idioma del teclado. El clic muestra la lista y la rueda pasa de uno a otro.
StorableModule {
    id: root

    module: "keyboard"

    implicitWidth: bar.vertical ? bar.cell : Math.max(BarMetrics.slot, 4 * Math.ceil((code.implicitWidth + 16) / 4))
    implicitHeight: bar.vertical ? BarMetrics.slot : bar.cell
    highlighted: popup.open
    onClicked: popup.toggle()

    Label {
        id: code
        anchors.centerIn: parent
        text: KeyboardLayouts.list[KeyboardLayouts.current]?.code ?? ""
        font.pixelSize: BarMetrics.text
        font.weight: Font.DemiBold
    }
    // Sin idiomas que informar, el botón igual lleva a la configuración.
    Symbol { anchors.centerIn: parent; visible: code.text === ""; text: "keyboard"; font.pixelSize: BarMetrics.glyph }

    KeyboardWheel { parent: root.hitArea }

    BarPopup {
        id: popup
        bar: root.bar
        target: root
        grabFocus: true

        KeyboardPanel { onDone: popup.open = false }
    }
}

import QtQuick
import qs.components
import qs.config
import qs.services

// Baterías de los dispositivos conectados: un solo ícono, que cambia de color si
// alguna está baja, o cada una con su nivel. El clic las muestra con su nombre.
StorableModule {
    id: root

    module: "battery"

    // Sin dispositivos que informar, queda el ícono.
    readonly property bool levels: Config.battery.view === "levels" && Batteries.list.length > 0

    implicitWidth: bar.vertical ? bar.cell : levels ? 4 * Math.ceil((detail.width + 16) / 4) : BarMetrics.slot
    implicitHeight: !bar.vertical ? bar.cell : levels ? detail.height + 12 : BarMetrics.slot
    highlighted: popup.open
    onClicked: popup.toggle()

    Loader {
        id: detail
        anchors.centerIn: parent
        active: root.levels
        sourceComponent: BatteryLevels { vertical: root.bar.vertical }
    }
    Symbol {
        anchors.centerIn: parent
        visible: !root.levels
        text: "battery_android_frame_full"
        font.pixelSize: BarMetrics.glyph
        color: Batteries.anyLow ? Theme.attention : Theme.text
    }

    BarPopup {
        id: popup
        bar: root.bar
        target: root
        grabFocus: true
        // Los dispositivos pueden conectarse con el panel abierto.
        canvas: Qt.size(300 + Theme.padding * 2, 420)

        Loader {
            active: popup.open
            sourceComponent: BatteryPanel { onDone: popup.open = false }
        }
    }
}

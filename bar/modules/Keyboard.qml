import QtQuick
import qs.components
import qs.config
import qs.platform.kde

// Idioma del teclado. El clic muestra la lista y la rueda pasa de uno a otro.
Pressable {
    id: root

    required property var bar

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

    WheelHandler {
        property real sum: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            sum += event.angleDelta.y;
            if (Math.abs(sum) < 120)
                return;
            if (sum > 0)
                KeyboardLayouts.previous();
            else
                KeyboardLayouts.next();
            sum = 0;
        }
    }

    BarPopup {
        id: popup
        bar: root.bar
        target: root
        grabFocus: true

        MenuList {
            width: 280
            entries: KeyboardLayouts.list.map((l, i) => ({ text: l.name, checked: i === KeyboardLayouts.current, run: () => KeyboardLayouts.pick(i) }))
                .concat([{ separator: true }, { text: I18n.tr("Agregar o quitar idiomas"), icon: "settings", run: () => Desktop.openSettings("kcm_keyboard") }])
            onPicked: entry => {
                popup.open = false;
                entry.run();
            }
        }
    }
}

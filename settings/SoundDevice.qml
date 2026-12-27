import QtQuick
import qs.components
import qs.config
import qs.platform.kde
import qs.quick
import qs.services

// Salida o entrada de sonido. La predeterminada muestra su volumen y puertos.
Column {
    id: root

    required property var device
    property string icon: ""
    property bool input: false
    default property alias extra: more.data

    width: parent ? parent.width : 0

    Pressable {
        x: 4
        width: parent.width - 8
        height: 48
        onClicked: root.device.default = true
        Symbol { x: 12; anchors.verticalCenter: parent.verticalCenter; text: root.icon; color: root.device.default ? Theme.accent : Theme.text }
        Label { x: 46; width: parent.width - 90; anchors.verticalCenter: parent.verticalCenter; text: root.device.description; font.pixelSize: Theme.fontSize + 1 }
        Symbol { x: parent.width - width - 12; anchors.verticalCenter: parent.verticalCenter; visible: root.device.default; text: "check"; color: Theme.accent }
    }
    Column {
        visible: root.device.default
        width: parent.width

        SliderRow {
            x: 8
            width: parent.width - 20
            wheel: false
            iconEnabled: true
            icon: root.input ? (dimmed ? "mic_off" : "mic") : Audio.icon(value, dimmed)
            value: Sound.level(root.device)
            dimmed: root.device.muted
            onIconClicked: root.device.muted = !root.device.muted
            onMoved: v => Sound.setLevel(root.device, v)
        }
        SelectOption {
            visible: options.length > 1
            title: I18n.tr("Conector")
            options: Sound.usable(root.device.ports).filter(p => !p.out || p.value === current)
            current: root.device.activePortIndex
            onPicked: v => root.device.activePortIndex = v
        }
        Column { id: more; width: parent.width }
    }
}

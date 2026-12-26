import QtQuick
import Quickshell.Bluetooth
import qs.components
import qs.config
import qs.platform.kde
import qs.services

DetailPage {
    id: root

    signal done

    function symbol(device: var): string {
        const i = device.icon;
        return i.includes("head") ? "headphones" : i.includes("audio") ? "speaker" : i.includes("mouse") ? "mouse"
            : i.includes("keyboard") ? "keyboard" : i.includes("gaming") ? "sports_esports" : i.includes("phone") ? "smartphone" : "bluetooth";
    }
    function note(device: var): string {
        if (device.pairing) return "Vinculando…";
        if (device.state === BluetoothDeviceState.Connecting) return "Conectando…";
        if (device.connected) return "Conectado" + (device.batteryAvailable ? " · " + Math.round(device.battery * 100) + " %" : "");
        return device.paired ? "Vinculado" : "";
    }

    title: "Bluetooth"
    switchable: true
    checked: Connectivity.bluetoothOn
    onToggled: Connectivity.setBluetooth(!Connectivity.bluetoothOn)
    settingsText: "Más opciones de Bluetooth"
    onSettings: {
        Desktop.openSettings("kcm_bluetooth");
        done();
    }

    Binding {
        target: Connectivity.adapter
        when: Connectivity.bluetoothOn
        property: "discovering"
        value: true
        restoreMode: Binding.RestoreNone
    }
    Component.onDestruction: if (Connectivity.bluetoothOn) Connectivity.adapter.discovering = false

    Label {
        visible: Connectivity.devices.length === 0
        width: parent.width
        height: visible ? 60 : 0
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: Theme.textMuted
        text: Connectivity.bluetoothOn ? "Buscando dispositivos…" : "El Bluetooth está apagado"
    }
    Repeater {
        model: Connectivity.devices

        DetailRow {
            required property var modelData
            highlighted: modelData.connected
            icon: root.symbol(modelData)
            title: modelData.name
            note: root.note(modelData)
            onClicked: {
                if (modelData.connected)
                    modelData.disconnect();
                else if (modelData.paired)
                    modelData.connect();
                else
                    modelData.pair();
            }
        }
    }
}

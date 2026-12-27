pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import qs.config

// Conexiones: Wi-Fi, cable, Bluetooth y modo avión.
Singleton {
    id: root

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool wired: Networking.devices.values.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property bool wifiOn: wifi !== null && Networking.wifiEnabled
    readonly property var active: wifiOn ? wifi.networks.values.find(n => n.connected) ?? null : null
    readonly property var networks: wifiOn ? wifi.networks.values.filter(n => n.name).sort((a, b) =>
        (b.connected - a.connected) || (b.known - a.known) || b.signalStrength - a.signalStrength) : []

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool bluetoothOn: adapter !== null && adapter.enabled
    readonly property var devices: bluetoothOn ? adapter.devices.values.filter(d => d.name).sort((a, b) =>
        (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name)) : []
    readonly property var connectedDevices: devices.filter(d => d.connected)

    readonly property bool canFly: wifi !== null || adapter !== null
    readonly property bool airplane: canFly && !wifiOn && !bluetoothOn
    // Qué estaba encendido antes del modo avión.
    property var before: ({ wifi: true, bluetooth: true })

    readonly property string icon: airplane && !wired ? "flight" : wired ? "lan" : active ? signalIcon(active.signalStrength)
        : wifiOn ? "signal_wifi_0_bar" : "wifi_off"

    // Algunos backends informan la señal de 0 a 1 y otros de 0 a 100.
    function signalIcon(strength: real): string {
        const s = strength > 1 ? strength / 100 : strength;
        return s > 0.75 ? "signal_wifi_4_bar" : s > 0.5 ? "network_wifi_3_bar" : s > 0.25 ? "network_wifi_2_bar" : "network_wifi_1_bar";
    }
    function deviceIcon(device: var): string {
        const i = device.icon;
        return i.includes("head") ? "headphones" : i.includes("audio") ? "speaker" : i.includes("mouse") ? "mouse"
            : i.includes("keyboard") ? "keyboard" : i.includes("gaming") ? "sports_esports" : i.includes("phone") ? "smartphone" : "bluetooth";
    }
    function deviceNote(device: var): string {
        if (device.pairing) return I18n.tr("Vinculando…");
        if (device.state === BluetoothDeviceState.Connecting) return I18n.tr("Conectando…");
        if (device.connected) return I18n.tr("Conectado") + (device.batteryAvailable ? " · " + Math.round(device.battery * 100) + I18n.tr(" %") : "");
        return device.paired ? I18n.tr("Vinculado") : "";
    }
    function setWifi(on: bool): void {
        Networking.wifiEnabled = on;
    }
    function setBluetooth(on: bool): void {
        if (adapter)
            adapter.enabled = on;
    }
    function setAirplane(on: bool): void {
        if (on) {
            before = { wifi: wifiOn, bluetooth: bluetoothOn };
            setWifi(false);
            setBluetooth(false);
        } else {
            setWifi(before.wifi);
            setBluetooth(before.bluetooth);
        }
    }
}

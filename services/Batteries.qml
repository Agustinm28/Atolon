pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.config

// Baterías de los dispositivos conectados y, si es portátil, la del equipo.
Singleton {
    id: root

    readonly property var list: UPower.devices.values.filter(d => d.ready && d.type !== UPowerDeviceType.LinePower && d.percentage > 0)

    readonly property bool anyLow: list.some(d => low(d))

    function name(device: var): string {
        return device.model || (device.isLaptopBattery ? I18n.tr("Batería") : I18n.tr("Dispositivo"));
    }
    function icon(device: var): string {
        if (device.isLaptopBattery)
            return "laptop";
        switch (device.type) {
        case UPowerDeviceType.Mouse: return "mouse";
        case UPowerDeviceType.Keyboard: return "keyboard";
        case UPowerDeviceType.Headset:
        case UPowerDeviceType.Headphones: return "headphones";
        case UPowerDeviceType.Speakers:
        case UPowerDeviceType.OtherAudio: return "speaker";
        case UPowerDeviceType.GamingInput: return "sports_esports";
        case UPowerDeviceType.Phone: return "smartphone";
        case UPowerDeviceType.Tablet: return "tablet";
        case UPowerDeviceType.Pen: return "stylus";
        case UPowerDeviceType.Touchpad: return "trackpad_input";
        case UPowerDeviceType.Wearable: return "watch";
        }
        return "battery_android_frame_full";
    }
    function percent(device: var): int { return Math.round(device.percentage * 100); }
    function charging(device: var): bool { return device.state === UPowerDeviceState.Charging; }
    function low(device: var): bool { return device.percentage < 0.2 && !charging(device); }
}

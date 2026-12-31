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

    // Los auriculares informan cada lado y el estuche por separado: van juntos, como un solo dispositivo.
    readonly property var groups: {
        const found = [];
        for (const device of list) {
            const model = part(device) ? device.model.replace(side, " ").trim() : "";
            const same = model ? found.find(g => g.model === model && !g.parts.some(d => part(d) === part(device))) : null;
            if (same)
                same.parts.push(device);
            else
                found.push({ model: model, parts: [device] });
        }
        const order = ["left", "right", "case"];
        return found.map(g => {
            const many = g.parts.length > 1;
            const parts = g.parts.sort((a, b) => order.indexOf(part(a)) - order.indexOf(part(b)));
            const read = parts.filter(d => known(d));
            return {
                parts: parts,
                name: many ? g.model : name(parts[0]),
                icon: many ? "earbuds_2" : icon(parts[0]),
                // La más baja es la que se avisa.
                device: (read.length ? read : parts).reduce((a, b) => b.percentage < a.percentage ? b : a)
            };
        });
    }
    readonly property var side: /\s+(left|right|(?:charging )?case)$/i

    // "left", "right" o "case"; vacío, si no es una parte de unos auriculares.
    function part(device: var): string {
        if (![UPowerDeviceType.Headset, UPowerDeviceType.Headphones, UPowerDeviceType.OtherAudio].includes(device.type))
            return "";
        const found = (device.model || "").match(side);
        return found ? found[1].toLowerCase().replace("charging ", "") : "";
    }
    function partIcon(device: var): string { return "earbud_" + part(device); }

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
    // Apagado o guardado, UPower inventa un nivel: 50 %.
    function known(device: var): bool { return device.isPresent || device.state !== UPowerDeviceState.Unknown; }
    function level(device: var): string { return known(device) ? percent(device) + I18n.tr(" %") : "—"; }
    function percent(device: var): int { return Math.round(device.percentage * 100); }
    function charging(device: var): bool { return device.state === UPowerDeviceState.Charging; }
    function low(device: var): bool { return known(device) && device.percentage < 0.2 && !charging(device); }
}

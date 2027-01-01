pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.config

// Baterías de los dispositivos conectados y, si es portátil, la del equipo.
Singleton {
    id: root

    readonly property var all: UPower.devices.values.filter(d => d.ready && d.type !== UPowerDeviceType.LinePower)
    // Apagado o guardado, UPower inventa un nivel: 50 %. No se muestra hasta que lo informe.
    readonly property var list: all.filter(d => known(d))

    readonly property bool anyLow: list.some(d => low(d))

    // Un dispositivo puede informar varias baterías, como cada auricular y su estuche: van juntas.
    readonly property var groups: {
        const found = [];
        for (const device of all) {
            const key = owner(device);
            const same = key ? found.find(g => g.key === key) : null;
            if (same)
                same.devices.push(device);
            else
                found.push({ key: key, devices: [device] });
        }
        return found.map(g => describe(g.devices)).filter(g => g.parts.length > 0);
    }

    // El dispositivo físico de cada batería, según el sistema.
    property var parents: ({})
    readonly property var paths: all.map(d => d.nativePath).filter(path => path && !path.includes("/"))
    readonly property string pathsText: paths.join("\n")
    onPathsTextChanged: Qt.callLater(findParents)
    Component.onCompleted: findParents()

    readonly property var side: /[\s(-]+(left|right|(?:charging )?case)\)?$/i

    function findParents(): void {
        finder.running = false;
        if (!paths.length)
            return;
        finder.asked = paths;
        finder.running = true;
    }
    Process {
        id: finder
        property var asked: []
        command: ["sh", "-c", 'for name; do readlink -e "/sys/class/power_supply/$name/device" || echo; done', "sh"].concat(asked)
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                const found = {};
                finder.asked.forEach((path, i) => found[path] = lines[i] ?? "");
                root.parents = found;
            }
        }
    }

    // Lo que comparten las baterías de un mismo dispositivo; vacío, si va sola.
    function owner(device: var): string {
        if (device.isLaptopBattery)
            return "";
        const model = device.model || "";
        // Sin un dispositivo del sistema, queda el nombre: «X Left» y «X Right».
        return parents[device.nativePath] || (side.test(model) ? model.replace(side, "") : "");
    }
    // Nombre, ícono y partes con su nivel. `split`: informa más de una, aunque ahora se vea una sola.
    function describe(devices: var): var {
        if (devices.length === 1)
            return { split: false, name: name(devices[0]), icon: icon(devices[0]), device: devices[0], parts: devices.filter(d => known(d)).map(d => ({ device: d, icon: "", label: "" })) };
        const words = devices.map(d => (d.model || "").split(/\s+/));
        let common = 0;
        while (words.every(w => common < w.length && w[common] === words[0][common]))
            common++;
        const clean = text => text.replace(/^[\s(:-]+|[\s):-]+$/g, "");
        const order = ["left", "right", "case"];
        const audio = devices.every(d => [UPowerDeviceType.Headset, UPowerDeviceType.Headphones, UPowerDeviceType.OtherAudio].includes(d.type));
        const every = devices.map((device, i) => {
            const label = clean(words[i].slice(common).join(" "));
            const place = order.indexOf(label.toLowerCase().replace("charging ", ""));
            return {
                device: device,
                place: place < 0 ? order.length + i : place,
                icon: audio && place >= 0 ? "earbud_" + order[place] : "",
                label: label.toLowerCase() === "left" ? I18n.tr("Izquierdo") : label.toLowerCase() === "right" ? I18n.tr("Derecho") : label || (i + 1) + " ·"
            };
        }).sort((a, b) => a.place - b.place);
        const parts = every.filter(p => known(p.device));
        return {
            split: true,
            name: clean(words[0].slice(0, common).join(" ")) || name(devices[0]),
            icon: every.some(p => p.icon) ? "earbuds_2" : icon(devices[0]),
            parts: parts,
            // La más baja es la que se avisa.
            device: parts.map(p => p.device).reduce((a, b) => a && a.percentage <= b.percentage ? a : b, null)
        };
    }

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
    function known(device: var): bool { return device.percentage > 0 && (device.isPresent || device.state !== UPowerDeviceState.Unknown); }
    function percent(device: var): int { return Math.round(device.percentage * 100); }
    function charging(device: var): bool { return device.state === UPowerDeviceState.Charging; }
    function low(device: var): bool { return device.percentage < 0.2 && !charging(device); }
}

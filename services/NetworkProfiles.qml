pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Conexiones guardadas y datos de cada interfaz, a través de nmcli. Las
// contraseñas nunca se leen: las administra NetworkManager.
Singleton {
    id: root

    // { uuid, type, device, active, autoconnect, name }
    property var profiles: []
    // { device, type, mac, connected, speed, ip4, gateway, dns, ip6 }
    property var links: []
    // Configuración IPv4 por uuid: { method, address, gateway, dns }
    property var details: ({})
    property string error: ""
    property bool watching: false
    readonly property bool busy: writer.running

    readonly property var env: ({ LC_ALL: "C" })

    function kind(type: string): string {
        return ({ "802-3-ethernet": I18n.tr("Cable"), ethernet: I18n.tr("Cable"), "802-11-wireless": "Wi-Fi", wifi: "Wi-Fi", vpn: "VPN", wireguard: "VPN WireGuard",
            bridge: I18n.tr("Puente"), tun: I18n.tr("Túnel"), bluetooth: "Bluetooth", gsm: I18n.tr("Datos móviles") })[type] ?? type;
    }
    function icon(type: string): string {
        return type.includes("wireless") || type === "wifi" ? "wifi" : type.includes("ethernet") ? "lan"
            : type === "vpn" || type === "wireguard" ? "vpn_key" : type === "bluetooth" ? "bluetooth" : "device_hub";
    }
    function validIp(text: string): bool {
        const parts = text.split(".");
        return parts.length === 4 && parts.every(p => /^\d{1,3}$/.test(p) && Number(p) < 256);
    }
    function validAddress(text: string): bool {
        const [ip, prefix, extra] = text.split("/");
        return extra === undefined && validIp(ip) && /^\d{1,2}$/.test(prefix ?? "") && Number(prefix) >= 1 && Number(prefix) <= 32;
    }
    function dnsList(text: string): var {
        return text.split(/[\s,]+/).filter(t => t);
    }

    function refresh(): void {
        reader.running = true;
    }
    function load(uuid: string): void {
        detail.uuid = uuid;
        detail.running = true;
    }
    function run(args: var): void {
        if (busy)
            return;
        error = "";
        writer.command = args;
        writer.running = true;
    }
    function connect(uuid: string): void { run(["nmcli", "connection", "up", "uuid", uuid]); }
    function disconnect(uuid: string): void { run(["nmcli", "connection", "down", "uuid", uuid]); }
    function forget(uuid: string): void { run(["nmcli", "connection", "delete", "uuid", uuid]); }
    function setAutoconnect(uuid: string, on: bool): void {
        run(["nmcli", "connection", "modify", "uuid", uuid, "connection.autoconnect", on ? "yes" : "no"]);
    }
    // Los cambios de una conexión en uso rigen recién al volver a activarla.
    function save(uuid: string, values: var, active: bool): void {
        const manual = values.method === "manual";
        const dns = dnsList(values.dns);
        const args = ["ipv4.method", values.method, "ipv4.addresses", manual ? values.address : "", "ipv4.gateway", manual ? values.gateway : "",
            "ipv4.dns", dns.join(","), "ipv4.ignore-auto-dns", dns.length > 0 ? "yes" : "no"];
        run(["sh", "-c", "id=$1; again=$2; shift 2; nmcli connection modify uuid \"$id\" \"$@\" && if [ \"$again\" = 1 ]; then nmcli connection up uuid \"$id\"; fi", "sh", uuid, active ? "1" : "0"].concat(args));
    }

    Process {
        id: reader
        environment: root.env
        command: ["sh", "-c", "nmcli -t -e no -f UUID,TYPE,DEVICE,ACTIVE,AUTOCONNECT,NAME connection show; echo ==; "
            + "nmcli -t -e no -f GENERAL.DEVICE,GENERAL.TYPE,GENERAL.HWADDR,GENERAL.STATE,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP6.ADDRESS,CAPABILITIES.SPEED device show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [first, second] = text.split("==\n");
                // El nombre va último porque puede contener dos puntos.
                root.profiles = first.split("\n").filter(l => l).map(l => {
                    const [uuid, type, device, active, autoconnect, ...name] = l.split(":");
                    return { uuid, type, device, active: active === "yes", autoconnect: autoconnect === "yes", name: name.join(":") };
                }).filter(p => p.type !== "loopback").sort((a, b) => b.active - a.active || a.name.localeCompare(b.name));
                root.links = (second ?? "").split("\n\n").filter(b => b.trim()).map(block => {
                    const found = {};
                    for (const line of block.trim().split("\n")) {
                        const at = line.indexOf(":");
                        const key = line.slice(0, at).replace(/\[\d+\]$/, "");
                        const value = line.slice(at + 1).trim();
                        if (value && value !== "--")
                            found[key] = found[key] ? found[key] + ", " + value : value;
                    }
                    return { device: found["GENERAL.DEVICE"] ?? "", type: found["GENERAL.TYPE"] ?? "", mac: found["GENERAL.HWADDR"] ?? "",
                        connected: parseInt(found["GENERAL.STATE"]) === 100, speed: found["CAPABILITIES.SPEED"] ?? "", ip4: found["IP4.ADDRESS"] ?? "",
                        gateway: found["IP4.GATEWAY"] ?? "", dns: found["IP4.DNS"] ?? "", ip6: found["IP6.ADDRESS"] ?? "" };
                }).filter(l => l.type !== "loopback" && l.type !== "wifi-p2p");
            }
        }
    }
    Process {
        id: detail
        property string uuid: ""
        environment: root.env
        command: ["nmcli", "-t", "-e", "no", "-f", "ipv4.method,ipv4.addresses,ipv4.gateway,ipv4.dns", "connection", "show", "uuid", uuid]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const line of text.split("\n").filter(l => l))
                    found[line.slice(0, line.indexOf(":"))] = line.slice(line.indexOf(":") + 1).trim();
                const next = Object.assign({}, root.details);
                next[detail.uuid] = { method: found["ipv4.method"] ?? "auto", address: found["ipv4.addresses"] ?? "",
                    gateway: found["ipv4.gateway"] ?? "", dns: (found["ipv4.dns"] ?? "").replace(/,/g, ", ") };
                root.details = next;
            }
        }
    }
    Process {
        id: writer
        environment: root.env
        stderr: StdioCollector { id: problems }
        onExited: code => {
            if (code !== 0)
                root.error = problems.text.trim().split("\n").pop().replace(/^Error: /, "") || I18n.tr("nmcli terminó con el código ") + code;
            root.refresh();
        }
    }
    // Avisa de cualquier cambio mientras la página está abierta.
    Process {
        running: root.watching
        environment: root.env
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: debounce.restart() }
    }
    Timer { id: debounce; interval: 400; onTriggered: root.refresh() }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Ahorro de energía y bloqueo de pantalla de Plasma. Lee y escribe las mismas
// claves que su configuración, con sus mismos valores por defecto.
Singleton {
    id: root

    // "AC" (enchufado) o "Battery".
    property string profile: "AC"
    onProfileChanged: load()

    readonly property bool battery: profile === "Battery"
    readonly property var keys: ({
        dim: ["powerdevilrc", [profile, "Display"], "DimDisplayWhenIdle", "true"],
        dimAfter: ["powerdevilrc", [profile, "Display"], "DimDisplayIdleTimeoutSec", battery ? "120" : "300"],
        screenOff: ["powerdevilrc", [profile, "Display"], "TurnOffDisplayWhenIdle", "true"],
        screenOffAfter: ["powerdevilrc", [profile, "Display"], "TurnOffDisplayIdleTimeoutSec", battery ? "300" : "600"],
        lockedOffAfter: ["powerdevilrc", [profile, "Display"], "TurnOffDisplayIdleTimeoutWhenLockedSec", "60"],
        sleep: ["powerdevilrc", [profile, "SuspendAndShutdown"], "AutoSuspendAction", canSuspend ? "1" : "0"],
        sleepAfter: ["powerdevilrc", [profile, "SuspendAndShutdown"], "AutoSuspendIdleTimeoutSec", battery ? "600" : "900"],
        button: ["powerdevilrc", [profile, "SuspendAndShutdown"], "PowerButtonAction", "16"],
        lid: ["powerdevilrc", [profile, "SuspendAndShutdown"], "LidAction", canSuspend ? "1" : "64"],
        lock: ["kscreenlockerrc", ["Daemon"], "Autolock", "true"],
        lockAfter: ["kscreenlockerrc", ["Daemon"], "Timeout", "5"],
        lockResume: ["kscreenlockerrc", ["Daemon"], "LockOnResume", "true"]
    })
    property var values: ({})
    // Está el servicio que aplica los modos de rendimiento.
    property bool hasProfiles: false
    Process {
        running: true
        command: ["busctl", "--system", "get-property", "org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles", "org.freedesktop.UPower.PowerProfiles", "ActiveProfile"]
        onExited: code => root.hasProfiles = code === 0
    }

    property bool canSuspend: true
    property bool canHibernate: false
    readonly property bool ready: Object.keys(values).length > 0

    function number(key: string): int { return Number(values[key] ?? 0); }
    function on(key: string): bool { return values[key] === "true"; }

    function load(): void {
        reader.running = false;
        reader.running = true;
    }
    function set(changes: var): void {
        const next = Object.assign({}, values);
        const script = [];
        let locker = false, power = false;
        for (const key in changes) {
            const [file, groups, name] = keys[key];
            next[key] = String(changes[key]);
            script.push("kwriteconfig6 --file " + file + groups.map(g => " --group " + g).join("") + " --key " + name + " " + next[key]);
            locker = locker || file === "kscreenlockerrc";
            power = power || file === "powerdevilrc";
        }
        // Los servicios recién leen los archivos cuando se les avisa.
        if (power)
            script.push("qdbus6 org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement org.kde.Solid.PowerManagement.refreshStatus");
        if (locker)
            script.push("qdbus6 org.freedesktop.ScreenSaver /ScreenSaver org.kde.screensaver.configure");
        values = next;
        Quickshell.execDetached(["sh", "-c", script.join(" && ")]);
    }

    Process {
        id: reader
        command: ["sh", "-c", ["Suspend", "Hibernate"].map(a => "echo " + a + "=$(busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager Can" + a + ")").concat(
            Object.entries(root.keys).map(([key, [file, groups, name]]) =>
                "echo " + key + "=$(kreadconfig6 --file " + file + groups.map(g => " --group " + g).join("") + " --key " + name + ")")).join("; ")]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const line of text.split("\n").filter(l => l))
                    found[line.slice(0, line.indexOf("="))] = line.slice(line.indexOf("=") + 1);
                if (!("lock" in found))
                    return;
                const able = text => /yes|challenge/.test(text ?? "");
                root.canSuspend = able(found.Suspend);
                root.canHibernate = able(found.Hibernate);
                const next = {};
                for (const key in root.keys)
                    next[key] = found[key] || root.keys[key][3];
                root.values = next;
            }
        }
    }
}

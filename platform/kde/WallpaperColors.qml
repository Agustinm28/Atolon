pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.plasma.workspace.dbus as DBus
import qs.config

// Colores sacados del fondo del monitor principal, para quien los elige en
// Apariencia. Quedan guardados en Theme.paper, que comparten la barra y la configuración.
Singleton {
    id: root

    readonly property bool wanted: Config.color === Theme.fromPaper || Config.accent === Theme.fromPaper
    // Solo la barra sigue los cambios; la configuración pide los colores al abrirse.
    property bool following: false
    property int tries: 0

    function follow(): void {
        following = true;
    }
    function load(): void {
        tries = 0;
        settle.restart();
    }

    readonly property bool active: following && wanted
    onActiveChanged: if (active) load()

    // El más vivo de los colores de la imagen da el tono. Si todos son casi grises, gris.
    function take(colors: var): void {
        const chroma = c => Math.max(c.r, c.g, c.b) - Math.min(c.r, c.g, c.b);
        const best = Array.from(colors).reduce((a, b) => chroma(b) > chroma(a) ? b : a);
        const gray = chroma(best) < 0.08;
        const hue = Math.max(0, best.hslHue), sat = best.hslSaturation;
        const hex = c => "#" + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, "0")).join("");
        Theme.setPaper(hex(Qt.hsla(hue, gray ? 0 : Math.max(0.45, Math.min(0.75, sat)), 0.72, 1)),
                       hex(Qt.hsla(hue, gray ? 0 : Math.max(0.2, Math.min(0.4, sat)), 0.42, 1)));
    }

    // Plasma escribe varias veces seguidas al cambiar el fondo.
    Timer {
        id: settle
        interval: 400
        onTriggered: {
            if (reader.running)
                restart();
            else
                reader.running = true;
        }
    }
    Process {
        id: reader
        command: ["python3", Quickshell.shellPath("platform/kde/look.py"), "picture"]
        stdout: StdioCollector { id: output }
        onExited: code => {
            // Al iniciar la sesión, Plasma puede tardar más que Atolon en responder.
            if (code !== 0) {
                if (++root.tries < 10)
                    retry.restart();
                return;
            }
            const path = output.text.replace(/\n$/, "");
            picture.active = false;
            // Un color liso, un video o una presentación: queda el color del tema.
            if (!path)
                return Theme.setPaper("", "");
            picture.path = path;
            picture.active = true;
            unread.restart();
        }
    }
    Timer { id: retry; interval: 3000; onTriggered: settle.restart() }
    // Una imagen que no se puede leer no avisa.
    Timer {
        id: unread
        interval: 10000
        onTriggered: {
            picture.active = false;
            Theme.setPaper("", "");
        }
    }
    LazyLoader {
        id: picture
        property string path: ""
        ColorQuantizer {
            depth: 4
            rescaleSize: 128
            source: "file://" + picture.path.split("/").map(encodeURIComponent).join("/")
            onColorsChanged: {
                if (colors.length === 0)
                    return;
                unread.stop();
                root.take(colors);
            }
        }
    }

    // Plasma solo avisa de algunos cambios; los demás se ven en su archivo.
    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: "org.kde.plasmashell"
        path: "/PlasmaShell"
        iface: "org.kde.PlasmaShell"
        function dbuswallpaperChanged(screen) { if (root.active) root.load(); }
    }
    FileView {
        path: root.active ? (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/plasma-org.kde.plasma.desktop-appletsrc" : ""
        preload: false
        printErrors: false
        watchChanges: true
        onFileChanged: root.load()
    }
}

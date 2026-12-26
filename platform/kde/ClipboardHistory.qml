pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.plasma.private.clipboard

// Historial de Klipper, el mismo que usa Plasma. Solo puede haber un programa
// guardándolo, así que se carga cuando el panel de Plasma está reemplazado.
Singleton {
    id: root

    readonly property bool available: Session.replaced
    readonly property var model: loader.item
    readonly property alias saveImages: prefs.images
    readonly property alias maxItems: prefs.items

    function setOption(key: string, value: var): void {
        Quickshell.execDetached(["kwriteconfig6", "--file", "klipperrc", "--group", "General", "--key", key, String(value)]);
    }

    LazyLoader {
        id: loader
        active: root.available
        HistoryModel {}
    }

    QtObject {
        id: prefs
        readonly property string text: file.text()
        function read(key: string, fallback: string): string {
            const general = (text.split(/^\[General\]$/m)[1] ?? "").split(/^\[/m)[0];
            const found = general.match(new RegExp("^" + key + "=(.*)$", "m"));
            return found ? found[1] : fallback;
        }
        readonly property bool images: read("SaveImages", "false") === "true"
        readonly property int items: parseInt(read("MaxClipItems", "20"))
    }
    FileView {
        id: file
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/klipperrc"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }
}

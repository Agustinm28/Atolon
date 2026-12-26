pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Preferencias del usuario. Se guardan en ~/.config/atolon/config.json y se
// recargan en vivo. ATOLON_CONFIG permite usar otro archivo (pruebas, perfiles).
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/atolon"
    readonly property var modes: ["pill", "islands", "full"]
    readonly property var positions: ["bottom", "top", "left", "right"]

    property alias theme: adapter.theme
    property alias accent: adapter.accent
    property alias bar: adapter.bar
    property alias tasks: adapter.tasks
    property alias clock: adapter.clock

    function setBarOption(key: string, value: string, allowed: var): string {
        if (!allowed.includes(value))
            return "Valores posibles: " + allowed.join(", ");
        adapter.bar[key] = value;
        return "ok";
    }

    FileView {
        path: Quickshell.env("ATOLON_CONFIG") || root.dir + "/config.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            else
                console.warn("No se pudo leer la configuración:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: adapter

            property string theme: "windows11"
            // Vacío: usa el color de acento del tema.
            property string accent: ""

            property JsonObject bar: JsonObject {
                property string mode: "pill"
                property string position: "bottom"
                property bool autohide: true
                property int hideDelay: 450
                // Fracción del borde que ocupa la píldora; 0 la ajusta al contenido.
                property real length: 0.7
                property int thickness: 48
                property int margin: 8
                // Nombres de monitores (p. ej. "DP-3"); vacío: todos.
                property list<string> screens: []
                property list<string> start: []
                property list<string> center: ["launcher", "search", "tasks"]
                property list<string> end: ["clock"]
            }

            property JsonObject tasks: JsonObject {
                property list<string> launchers: ["preferred://filemanager", "preferred://browser"]
                property bool onlyCurrentDesktop: true
                property bool onlyCurrentScreen: false
            }

            property JsonObject clock: JsonObject {
                property string time: "HH:mm"
                property string date: "dd/MM/yyyy"
            }
        }
    }
}

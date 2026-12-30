pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Fondos animados de Wallpaper Engine. Los muestra un plugin de Plasma que se
// instala aparte; live.py los lista y le dice cuál usar.
Singleton {
    id: root

    readonly property string site: "https://github.com/RainyPixel/wallpaper-engine-kde-plugin"
    readonly property alias busy: adapter.busy
    readonly property alias error: adapter.error
    // La instalación del plugin: en qué paso va y cuánto avanzó, de 0 a 100.
    readonly property alias installing: setup.running
    readonly property alias step: setup.step
    readonly property alias progress: setup.progress
    readonly property alias setupError: setup.error
    // null hasta que se pide con load().
    property var info: null
    readonly property alias loading: reader.running
    // El menú con todas las opciones; al abrirlo se leen las del fondo en uso.
    property bool menu: false
    property var paper: null
    onMenuChanged: if (menu) loadPaper()
    // La pantalla que se configura; -1, todas. `view` es lo que muestra.
    property int screen: -1
    readonly property var view: info?.screens?.[screen] ?? info
    readonly property alias copying: copies.running
    readonly property alias copied: copies.progress
    readonly property alias copyError: copies.error

    function command(args: var): var {
        return ["python3", Quickshell.shellPath("platform/kde/live.py")].concat(args);
    }
    function scoped(args: var): var {
        return command((screen < 0 ? [] : ["--screen", String(screen)]).concat(args));
    }
    function pick(number: int): void {
        screen = number;
        if (menu)
            loadPaper();
    }
    function choose(path: string): void {
        change(["choose", path]);
    }
    function change(args: var): void {
        Quickshell.execDetached(scoped(args));
    }
    function set(option: string, value: var): void {
        change(["set", option, JSON.stringify(value)]);
    }
    // Las que un fondo reemplaza y las que definió su autor.
    function setOwn(option: string, value: var): void {
        change(["own", option, JSON.stringify(value)]);
    }
    function setProperty(key: string, value: var): void {
        change(["property", key, JSON.stringify(value)]);
    }
    function loadPaper(): void {
        paperReader.running = false;
        paperReader.running = true;
    }
    function install(): void {
        Quickshell.execDetached(["python3", Quickshell.shellPath("platform/kde/plugin.py"), "install"]);
    }
    function load(): void {
        reader.running = false;
        reader.running = true;
    }

    Timer {
        id: refresher
        interval: 150
        onTriggered: {
            if (root.info && !root.busy)
                root.load();
            if (root.menu && !root.busy)
                root.loadPaper();
        }
    }
    Process {
        id: paperReader
        command: root.scoped(["paper"])
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    if (text)
                        root.paper = JSON.parse(text);
                } catch (e) {
                    console.warn("No se pudieron leer las opciones del fondo:", e);
                }
            }
        }
    }
    Process {
        id: reader
        command: root.command(["info"])
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    if (text)
                        root.info = JSON.parse(text);
                } catch (e) {
                    console.warn("No se pudieron leer los fondos animados:", e);
                }
            }
        }
    }
    FileView {
        path: Config.dir + "/plugin.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: setup
            property bool running: false
            property string step: ""
            property int progress: 0
            property string error: ""
            // Al terminar puede haber fondos para mostrar.
            onRunningChanged: if (!running) refresher.restart()
        }
    }
    FileView {
        path: Config.dir + "/live-copy.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: copies
            property bool running: false
            property int progress: 0
            property string error: ""
        }
    }
    FileView {
        path: Config.dir + "/live.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: {
            reload();
            refresher.restart();
        }

        JsonAdapter {
            id: adapter
            property bool busy: false
            property string error: ""
        }
    }
}

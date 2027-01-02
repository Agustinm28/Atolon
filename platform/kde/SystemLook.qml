pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Aspecto de las apps y del escritorio. Los cambios los hace look.py, que deja el
// resultado en look.json; la barra los mantiene al día con follow().
Singleton {
    id: root

    readonly property alias fonts: adapter.fonts
    readonly property alias icons: adapter.icons
    readonly property alias shape: adapter.shape
    readonly property alias header: adapter.header
    readonly property alias opacity: adapter.opacity
    readonly property alias busy: adapter.busy
    readonly property alias error: adapter.error
    // La instalación de Darkly y Klassy: para qué parte, en qué paso va y cuánto avanzó, de 0 a 100.
    readonly property alias installing: setup.running
    readonly property alias installingFor: setup.part
    readonly property alias step: setup.step
    readonly property alias progress: setup.progress
    readonly property alias setupError: setup.error
    // Cambia cada vez que se cambian los íconos.
    readonly property alias redrawn: adapter.redrawn
    readonly property bool following: fonts || icons || shape || header || opacity
    // Lo que se puede elegir y lo que está en uso; null hasta que se pide con load().
    property var info: null

    readonly property string style: JSON.stringify({
        family: Theme.fontFamily, radius: Theme.radius, radiusSmall: Theme.radiusSmall,
        opacity: Math.round(Theme.popup.a * 100), accent: Theme.accent.toString(), dark: Theme.luma(Theme.text) > 0.5
    })

    function command(args: var): var {
        return ["python3", Quickshell.shellPath("platform/kde/look.py")].concat(args);
    }
    // Sin partes, todas las disponibles.
    function set(on: bool, parts: var): void {
        Quickshell.execDetached(command((on ? ["on", style] : ["off"]).concat(parts)));
    }
    function choose(what: string, value: string): void {
        Quickshell.execDetached(command([what, value]));
    }
    // Instala lo que falte, lo pone en uso y enciende esa parte.
    function install(part: string): void {
        Quickshell.execDetached(["python3", "-B", Quickshell.shellPath("platform/kde/styles.py"), "install", part, style]);
    }
    function load(): void {
        reader.running = false;
        reader.running = true;
    }
    // Solo la barra: con dos procesos se aplicaría cada cambio dos veces.
    function follow(): void {
        watching = true;
        settle.restart();
    }

    property bool watching: false
    // La primera vez que se usa Atolon, se enciende solo.
    property bool started: false
    onStyleChanged: if (watching) settle.restart()
    // Cada cambio reescribe el archivo, también los que hace la barra.
    Timer {
        id: refresher
        interval: 150
        onTriggered: if (root.info && !root.busy) root.load()
    }
    // Espera a que se suelte el control deslizante o termine de cargar el tema.
    Timer {
        id: settle
        interval: 700
        onTriggered: {
            if (updater.running)
                restart();
            else if (root.following || !root.started) {
                updater.command = root.command([root.started ? "update" : "start", root.style]);
                root.started = true;
                updater.running = true;
            }
        }
    }
    Process { id: updater }
    Process {
        id: reader
        command: root.command(["info"])
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    if (text)
                        root.info = JSON.parse(text);
                } catch (e) {
                    console.warn("No se pudo leer el aspecto del sistema:", e);
                }
            }
        }
    }

    FileView {
        path: Config.dir + "/styles.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: setup
            property bool running: false
            property string part: ""
            property string step: ""
            property int progress: 0
            property string error: ""
            onRunningChanged: if (!running) refresher.restart()
        }
    }
    Connections {
        target: Config
        function onReady() { file.reload(); }
    }
    FileView {
        id: file
        path: Config.dir + "/look.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: {
            reload();
            refresher.restart();
        }

        JsonAdapter {
            id: adapter
            property bool fonts: false
            property bool icons: false
            property bool shape: false
            property bool header: false
            property bool opacity: false
            property bool busy: false
            property string error: ""
            property int redrawn: 0
        }
    }
}

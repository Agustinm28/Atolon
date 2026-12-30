pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// El acento y el color de interfaz elegidos en Plasma, para quien los usa en Atolon. Los
// lee colors.py, que los deja en Theme.plasma, y son los de una instalación nueva.
Singleton {
    id: root

    readonly property bool wanted: Config.color === Theme.fromPlasma || Config.accent === Theme.fromPlasma
    // Solo la barra sigue los cambios; la configuración pide los colores al abrirse.
    property bool following: false
    readonly property bool active: following && wanted
    onActiveChanged: if (active) load()

    function load(): void { settle.restart(); }

    // Llama a `done` con los colores ya puestos: las apps toman los de Atolon después, y
    // así no pasan por otros.
    property var done: null
    function follow(done: var): void {
        root.done = done;
        if (Config.loaded)
            begin();
    }
    function begin(): void {
        if (Config.fresh)
            reader.running = true;
        else
            finish();
    }
    function finish(): void {
        const next = done;
        done = null;
        following = true;
        next();
    }
    Connections {
        target: Config
        function onLoadedChanged() { if (root.done) root.begin(); }
    }
    function adopt(): void {
        if (Theme.plasma.accent && Theme.plasma.color)
            Config.setLook(Theme.plasma.dark ? "atolon" : "sand", Theme.fromPlasma, Theme.fromPlasma);
    }

    // Plasma escribe varias veces seguidas al cambiar los colores.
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
        command: ["python3", Quickshell.shellPath("platform/kde/colors.py"), "plasma"]
        onExited: {
            Theme.reloadPlasma();
            if (!root.done)
                return;
            root.adopt();
            root.finish();
        }
    }
    // Con las apps siguiendo a Atolon quedan los que había antes; si no, los de ahora.
    FileView {
        path: root.active ? (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/kdeglobals" : ""
        preload: false
        printErrors: false
        watchChanges: true
        onFileChanged: root.load()
    }
    Connections {
        target: SystemColors
        function onActiveChanged() { if (root.active) root.load(); }
    }
}

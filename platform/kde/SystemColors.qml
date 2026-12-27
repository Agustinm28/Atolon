pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Colores del tema en las apps y ventanas. Los aplica colors.py, que deja el
// resultado en colors.json; la barra los mantiene al día con follow().
Singleton {
    id: root

    readonly property alias active: adapter.active
    readonly property alias busy: adapter.busy
    readonly property alias error: adapter.error

    readonly property string colors: JSON.stringify({
        background: Theme.background.toString(), popup: Theme.popup.toString(), text: Theme.text.toString(),
        textMuted: Theme.textMuted.toString(), accent: Theme.accent.toString(),
        accentText: Theme.accentText.toString(), attention: Theme.attention.toString()
    })
    property bool following: false
    // La primera vez que se usa Atolon, se enciende solo.
    property bool started: false

    function command(args: var): var {
        return ["python3", Quickshell.shellPath("platform/kde/colors.py")].concat(args);
    }
    function set(on: bool): void {
        Quickshell.execDetached(command(on ? ["on", colors] : ["off"]));
    }
    // Solo la barra: con dos procesos se aplicaría cada cambio dos veces.
    function follow(): void {
        following = true;
        settle.restart();
    }

    onColorsChanged: if (following) settle.restart()
    // Espera a que se suelte el control deslizante o termine de cargar el tema.
    Timer {
        id: settle
        interval: 700
        onTriggered: {
            if (updater.running)
                restart();
            else if (root.active || !root.started) {
                updater.command = root.command([root.started ? "update" : "start", root.colors]);
                root.started = true;
                updater.running = true;
            }
        }
    }
    Process { id: updater }

    Connections {
        target: Config
        function onReady() { file.reload(); }
    }
    FileView {
        id: file
        path: Config.dir + "/colors.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: adapter
            property bool active: false
            property bool busy: false
            property string error: ""
        }
    }
}

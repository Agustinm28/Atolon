pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Inicio de sesión de Atolon en SDDM. Lo instala y lo quita login.py, que pide la
// contraseña de administrador y deja el resultado en login.json.
Singleton {
    id: root

    // El sistema usa SDDM.
    readonly property alias available: adapter.available
    readonly property alias enabled: adapter.enabled
    // Lo instalado no tiene los últimos cambios de aspecto.
    readonly property alias stale: adapter.stale
    readonly property alias busy: adapter.busy
    readonly property alias error: adapter.error
    readonly property bool previewing: viewer.running

    function command(args: var): var {
        return ["python3", Quickshell.shellPath("platform/kde/login.py")].concat(args);
    }
    function set(on: bool): void {
        Quickshell.execDetached(command(on ? ["on", Lock.data] : ["off"]));
    }
    function check(): void {
        settle.restart();
    }
    function preview(): void {
        viewer.running = true;
    }
    Process { id: viewer; command: root.command(["preview", Lock.data]) }

    Connections {
        target: Lock
        function onDataChanged() { settle.restart(); }
    }
    Timer {
        id: settle
        interval: 300
        onTriggered: Quickshell.execDetached(root.command(["check", Lock.data]))
    }
    FileView {
        id: file
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/atolon/login.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: adapter
            property bool available: false
            property bool enabled: false
            property bool stale: false
            property bool busy: false
            property string error: ""
        }
    }
    Connections {
        target: Config
        function onReady() { file.reload(); }
    }
}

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
    // SDDM está instalado, aunque se use otro; si no, system dice si se puede instalar desde acá.
    readonly property alias installed: adapter.installed
    readonly property alias system: adapter.system
    // Recién elegido: se ve al reiniciar.
    readonly property alias pending: adapter.pending
    // Lo instalado no tiene los últimos cambios de aspecto.
    readonly property alias stale: adapter.stale
    // La pantalla de carga de Plasma muestra el fondo de Atolon.
    readonly property alias splash: adapter.splash
    readonly property alias busy: adapter.busy
    readonly property alias error: adapter.error
    readonly property bool previewing: viewer.running

    function command(args: var): var {
        return ["python3", Quickshell.shellPath("platform/kde/login.py")].concat(args);
    }
    function set(on: bool): void {
        Quickshell.execDetached(command(on ? ["on", Lock.data] : ["off"]));
    }
    function setSplash(on: bool): void {
        Quickshell.execDetached(command(on ? ["splash", Lock.data] : ["splash-off"]));
    }
    // La barra mantiene al día el fondo; la configuración es otro proceso.
    property bool following: false
    function follow(): void {
        following = true;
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
        function onDataChanged() { if (!root.following) settle.restart(); }
        function onSettled() { if (root.enabled || root.splash) settle.restart(); }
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
            property bool installed: false
            property string system: ""
            property bool pending: false
            property bool enabled: false
            property bool stale: false
            property bool splash: false
            property bool busy: false
            property string error: ""
        }
    }
    Connections {
        target: Config
        function onReady() { file.reload(); }
    }
}

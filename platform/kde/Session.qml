pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Lugar de Atolon en la sesión de Plasma. Los cambios los hace session.py, que
// sigue aunque se reinicie la barra y deja el resultado en session.json.
Singleton {
    id: root

    readonly property bool replaced: adapter.panel === "atolon"
    readonly property alias autostart: adapter.autostart
    readonly property alias meta: adapter.meta
    readonly property bool tiles: adapter.tiles === true
    readonly property alias tilesKeys: adapter.tilesKeys
    readonly property alias busy: adapter.busy
    readonly property alias error: adapter.error

    function run(args: var): void {
        Quickshell.execDetached(["python3", Quickshell.shellPath("platform/kde/session.py")].concat(args));
    }

    // El de las ventanas llegó después que los otros atajos: se asigna si esos están en uso y
    // nunca se eligió otra cosa.
    // Lo pide la barra, una vez; la configuración es otro proceso.
    property bool updating: false
    function updateKeys(): void {
        updating = true;
        file.reload();
    }

    Connections {
        target: Config
        function onReady() { file.reload(); }
    }
    FileView {
        id: file
        path: Quickshell.env("XDG_CONFIG_HOME") ? Quickshell.env("XDG_CONFIG_HOME") + "/atolon/session.json" : Quickshell.env("HOME") + "/.config/atolon/session.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: Qt.callLater(() => {
            if (!root.updating)
                return;
            root.updating = false;
            if (root.meta && !root.busy && typeof adapter.tiles !== "boolean")
                root.run(["tiles", "on"]);
        })

        JsonAdapter {
            id: adapter
            property string panel: "plasma"
            property bool autostart: false
            property bool meta: false
            property var tiles: null
            property string tilesKeys: "Meta+Z"
            property bool busy: false
            property string error: ""
        }
    }
}

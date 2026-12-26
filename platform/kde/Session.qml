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
    readonly property alias busy: adapter.busy
    readonly property alias error: adapter.error

    function run(args: var): void {
        Quickshell.execDetached(["python3", Quickshell.shellPath("platform/kde/session.py")].concat(args));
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

        JsonAdapter {
            id: adapter
            property string panel: "plasma"
            property bool autostart: false
            property bool meta: false
            property bool busy: false
            property string error: ""
        }
    }
}

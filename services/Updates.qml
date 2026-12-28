pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Versión instalada y versiones nuevas. El trabajo lo hace update.py, que deja el
// resultado en update.json.
Singleton {
    id: root

    readonly property alias current: adapter.current
    // "installed", "package" o "repository"
    readonly property alias kind: adapter.kind
    readonly property alias previous: adapter.previous
    readonly property alias error: adapter.error
    // "", "check", "download", "install" o "restart"
    readonly property alias step: adapter.step
    readonly property bool busy: step !== ""
    readonly property date checked: new Date(adapter.checked * 1000)
    readonly property bool everChecked: adapter.checked > 0
    // Las que faltan instalar, de la más nueva a la más vieja: { version, notes }.
    readonly property var news: adapter.news.map(r => ({ version: r.version, notes: r[I18n.language]?.length ? r[I18n.language] : r.en ?? [] }))
    readonly property bool available: news.length > 0

    // Revisa cómo está instalado. Crea el archivo de estado si falta: sin él no hay qué vigilar.
    function refresh(): void {
        status.running = true;
    }
    Process {
        id: status
        command: ["python3", Quickshell.shellPath("services/update.py"), "status"]
        onExited: file.reload()
    }
    // check, install o rollback
    function run(action: string): void {
        Quickshell.execDetached(["python3", Quickshell.shellPath("services/update.py"), action]);
    }

    // Solo la barra busca sola; la configuración es otro proceso.
    property bool following: false
    function follow(): void {
        following = true;
        refresh();
    }
    // La hora fija, y no la cuenta del temporizador, resiste suspensiones y reinicios.
    Timer {
        property bool first: true
        running: root.following && Config.updates.auto
        interval: first ? 60000 : 1800000
        repeat: true
        onTriggered: {
            first = false;
            if (!root.busy && Date.now() / 1000 >= adapter.next)
                Quickshell.execDetached(["python3", Quickshell.shellPath("services/update.py"), "watch",
                    I18n.tr("Hay una versión nueva de Atolon"), I18n.tr("Versión"), I18n.tr("Ver")]);
        }
    }

    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/atolon/update.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: adapter
            property string kind: ""
            property string current: ""
            property string previous: ""
            property string step: ""
            property string error: ""
            property real checked: 0
            property real next: 0
            property var news: []
        }
    }
}

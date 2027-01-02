pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// El aviso de volumen de Plasma se apaga mientras se usa el de Atolon. Lo hace
// osd.py, que deja el resultado en osd.json.
Singleton {
    id: root

    // Probando Atolon sin que arranque con la sesión, el de Plasma queda: al cerrarlo haría falta.
    readonly property bool wanted: Config.osd.enabled && (Session.replaced || Session.autostart)
    property bool following: false

    // Solo la barra: la configuración es otro proceso.
    function follow(): void {
        following = true;
        settle.restart();
    }

    onWantedChanged: if (following) settle.restart()
    Timer {
        id: settle
        interval: 500
        onTriggered: {
            if (!Config.loaded || Session.busy || writer.running)
                restart();
            else if (root.wanted !== adapter.active)
                writer.exec(["python3", "-B", Quickshell.shellPath("platform/kde/osd.py"), root.wanted ? "on" : "off"]);
        }
    }
    Process {
        id: writer
        onExited: code => {
            file.reload();
            // Si cambió mientras tanto, se vuelve a mirar.
            if (code === 0)
                settle.restart();
        }
    }
    FileView {
        id: file
        path: Config.dir + "/osd.json"
        blockLoading: true
        printErrors: false

        JsonAdapter {
            id: adapter
            property bool active: false
        }
    }
}

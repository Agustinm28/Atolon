pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Apps ordenadas por fecha de instalación, primero las últimas.
Singleton {
    id: root

    property var dates: ({})
    readonly property var list: Apps.list.filter(e => dates[e.id])
        .sort((a, b) => dates[b.id] - dates[a.id] || a.name.localeCompare(b.name))

    // El catálogo se vuelve a leer seguido: solo importa si cambió qué apps hay.
    readonly property string ids: Apps.list.map(e => e.id).join("\n")
    onIdsChanged: if (ids) settle.restart()

    // Al actualizar un paquete, su acceso puede faltar por un instante.
    Timer {
        id: settle
        interval: 1000
        onTriggered: {
            if (reader.running)
                return restart();
            reader.command = ["python3", Quickshell.shellPath("services/installed.py")].concat(root.ids.split("\n"));
            reader.running = true;
        }
    }
    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.dates = JSON.parse(text);
                } catch (e) {
                    console.warn("No se pudo leer cuándo se instalaron las apps:", e);
                }
            }
        }
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Orden de los íconos de la barra. Cada monitor tiene su propia lista de tareas:
// por acá se enteran de lo que se arrastra en otro, y recuperan su orden al
// reiniciarse, también el de las apps que no están fijadas.
Singleton {
    id: root

    // Se arrastró un ícono en `screen`; `keys` son las apps, en su orden nuevo.
    signal arranged(string screen, var keys)

    function saved(screen: string): var {
        return Array.from(adapter.screens[screen] ?? []);
    }
    function save(screen: string, keys: var): void {
        if (JSON.stringify(keys) === JSON.stringify(saved(screen)))
            return;
        adapter.screens = Object.assign({}, adapter.screens, { [screen]: keys });
        file.writeAdapter();
    }

    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/atolon/tasks.json"
        blockLoading: true
        printErrors: false
        JsonAdapter {
            id: adapter
            property var screens: ({})
        }
    }
}

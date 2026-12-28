pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Apps excluidas de la frecuencia variable. Las reglas las maneja vrr.py.
Singleton {
    id: root

    property var rules: []
    property string error: ""
    // Esperando el clic en una ventana.
    property bool picking: false
    readonly property bool busy: worker.running

    function run(args: var): void {
        if (worker.running)
            return;
        picking = args[0] === "pick";
        worker.command = ["python3", Quickshell.shellPath("platform/kde/vrr.py")].concat(args);
        worker.running = true;
    }
    function reload(): void { run(["list"]); }
    // La clase de una ventana suele ser el id de la app o la que declara su acceso.
    function classes(entry: var): var { return [entry.id, entry.startupClass].filter(c => c); }
    function add(entry: var): void { run(["add", entry.name].concat(classes(entry))); }
    function pick(): void { run(["pick"]); }
    function remove(rule: var): void { run(["remove", rule.id]); }

    function matches(rule: var, entry: var): bool {
        return classes(entry).some(c => {
            // «nombre clase»: del acceso solo se conoce la segunda.
            if (rule.whole)
                return rule.match === 1 && rule.class.trim().split(/\s+/).pop() === c;
            if (rule.match === 1)
                return rule.class === c;
            if (rule.match === 2)
                return c.includes(rule.class);
            try {
                return new RegExp(rule.class.replace(/^\(\?i\)/, ""), "i").test(c);
            } catch (e) {
                return false;
            }
        });
    }

    Process {
        id: worker
        stdout: StdioCollector {
            onStreamFinished: {
                root.picking = false;
                try {
                    const answer = JSON.parse(text);
                    root.rules = answer.rules;
                    root.error = answer.error;
                } catch (e) {
                    console.warn("No se pudieron leer las reglas de KWin:", e);
                }
            }
        }
    }
}

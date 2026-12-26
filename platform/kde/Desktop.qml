pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.coreaddons as KCore

// Acciones del escritorio que dependen de Plasma.
Singleton {
    id: root

    readonly property string userName: user.fullName || user.loginName
    readonly property url userIcon: user.faceIconUrl

    KCore.KUser { id: user }

    function call(service: string, path: string, method: string, args: var): void {
        Quickshell.execDetached(["qdbus6", service, path, method].concat(args ?? []));
    }
    // kstart lanza la app en su propio scope de systemd, como hace Plasma.
    function launch(id: string): void { Quickshell.execDetached(["kstart", "--application", id]); }
    // Sin módulo abre la pantalla principal.
    function openSettings(module: string): void {
        Quickshell.execDetached(["systemsettings"].concat(module ? [module] : []));
    }
    function searchEverywhere(text: string): void { call("org.kde.krunner", "/App", "query", [text]); }

    function lock(): void { Quickshell.execDetached(["loginctl", "lock-session"]); }
    function suspend(): void { Quickshell.execDetached(["systemctl", "suspend"]); }
    // Plasma pide confirmación antes de cada una de estas acciones.
    function prompt(action: string): void { call("org.kde.LogoutPrompt", "/LogoutPrompt", action, []); }

    function withActiveOutput(callback: var): void {
        output.callback = callback;
        output.running = true;
    }
    Process {
        id: output
        property var callback: null
        command: ["qdbus6", "org.kde.KWin", "/KWin", "org.kde.KWin.activeOutputName"]
        stdout: StdioCollector {
            onStreamFinished: if (output.callback) output.callback(text.trim())
        }
    }
}

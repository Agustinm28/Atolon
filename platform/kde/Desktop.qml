pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.coreaddons as KCore
import qs.config

// Acciones del escritorio que dependen de Plasma.
Singleton {
    id: root

    readonly property string userName: user.fullName || user.loginName
    readonly property url userIcon: user.faceIconUrl

    KCore.KUser { id: user }

    function call(service: string, path: string, method: string, args: var): void {
        Quickshell.execDetached(["qdbus6", service, path, method].concat(args ?? []));
    }
    // Abre un programa sin el ajuste de memoria que el lanzador le da a la barra.
    function run(command: var): void {
        Quickshell.execDetached({ command: Array.from(command), environment: { MALLOC_CONF: null } });
    }
    // kstart lanza la app en su propio scope de systemd, como hace Plasma.
    function launch(id: string): void { run(["kstart", "--application", id]); }
    // Sin módulo abre la pantalla principal.
    function openSettings(module: string): void {
        run(["systemsettings"].concat(module ? [module] : []));
    }
    // La configuración de Atolon es otro proceso: si ya está abierta, la trae al frente.
    function openAtolonSettings(page: string): void {
        Quickshell.execDetached([Quickshell.shellPath("bin/atolon"), "settings", page]);
    }
    readonly property string monitorId: "org.kde.plasma-systemmonitor"
    // La segunda vez, las ventanas vuelven a su lugar.
    function toggleDesktop(): void {
        call("org.kde.kglobalaccel", "/component/kwin", "org.kde.kglobalaccel.Component.invokeShortcut", ["Show Desktop"]);
    }
    // `zone`: [x, y, ancho, alto] en fracciones de la pantalla.
    function tile(window: string, zone: var): void {
        Quickshell.execDetached(["python3", Quickshell.shellPath("platform/kde/tile.py"), window].concat(zone.concat([Config.tiles.gap]).map(String)));
    }
    function openFile(path: string): void { run(["xdg-open", path]); }
    function searchEverywhere(text: string): void { call("org.kde.krunner", "/App", "query", [text]); }

    // Al reiniciarse, Plasma cede las notificaciones si Atolon ya las espera, y
    // las recupera si Atolon no está. Las ventanas abiertas no se ven afectadas.
    readonly property string restartPlasma: "systemctl --user restart plasma-plasmashell.service"
    function takeNotifications(): void {
        Quickshell.execDetached(["sh", "-c", restartPlasma]);
    }
    // Quickshell no libera las notificaciones hasta cerrarse: se cierra, vuelve
    // Plasma y se abre de nuevo, como servicio si estaba así.
    function returnNotifications(): void {
        Quickshell.execDetached(["sh", "-c", "if systemctl --user -q is-active atolon.service; then systemctl --user stop atolon.service; " + restartPlasma
            + "; systemctl --user start atolon.service; else qs kill -p \"$0\"; sleep 0.5; " + restartPlasma + "; exec \"$0/bin/atolon\"; fi", Quickshell.shellDir]);
    }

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

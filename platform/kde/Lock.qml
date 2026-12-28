pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.plasma.workspace.dbus as DBus
import qs.config

// Pantalla de bloqueo de Atolon. lock.py la pone en Plasma o devuelve la suya, y
// deja el resultado en lock.json.
Singleton {
    id: root

    readonly property alias enabled: adapter.enabled
    // Falta cerrar la sesión y volver a entrar.
    readonly property alias pending: adapter.pending
    readonly property alias error: adapter.error
    readonly property bool previewing: viewer.running

    // El bloqueo corre aparte y no puede leer la configuración: se le deja escrita.
    readonly property string data: JSON.stringify({
        wallpaper: Config.lock.wallpaper,
        look: {
            accent: String(Theme.accent), accentText: String(Theme.accentText), text: String(Theme.text), popup: String(Theme.popup),
            surfaceHover: String(Theme.surfaceHover), border: String(Theme.border), radius: Theme.radius, fontFamily: Theme.fontFamily, animation: Theme.animation
        },
        clock: { time: Config.lock.time || Config.clock.time, locale: I18n.locale.name },
        options: { blur: Config.lock.blur, date: Config.lock.date, avatar: Config.lock.avatar, media: Config.lock.media, actions: Config.lock.actions },
        texts: {
            password: I18n.tr("Contraseña"), unlock: I18n.tr("Desbloquear"), failed: I18n.tr("Contraseña incorrecta"), caps: I18n.tr("Bloq Mayús activado"),
            fingerprint: I18n.tr("También podés usar tu huella"), smartcard: I18n.tr("También podés usar tu tarjeta"),
            user: I18n.tr("Usuario"), other: I18n.tr("Otro usuario"), suspend: I18n.tr("Suspender"), switchUser: I18n.tr("Cambiar de usuario"),
            cancel: I18n.tr("Cancelar"), reboot: I18n.tr("Reiniciar"), powerOff: I18n.tr("Apagar"),
            askSuspend: I18n.tr("¿Suspender el equipo?"), askReboot: I18n.tr("¿Reiniciar el equipo?"), askPowerOff: I18n.tr("¿Apagar el equipo?")
        }
    })

    function command(args: var): var {
        return ["python3", Quickshell.shellPath("platform/kde/lock.py")].concat(args);
    }
    function set(on: bool): void {
        Quickshell.execDetached(command(on ? ["on", data] : ["off"]));
    }
    function preview(): void {
        viewer.running = true;
    }

    // Solo la barra lo mantiene al día; la configuración es otro proceso.
    property bool following: false
    // Pasó un cambio de aspecto o de fondo.
    signal settled
    function follow(): void {
        following = true;
        settle.restart();
    }
    onDataChanged: if (following) settle.restart()
    Timer {
        id: settle
        interval: 1500
        onTriggered: {
            if (root.enabled)
                Quickshell.execDetached(root.command(["update", root.data]));
            root.settled();
        }
    }
    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: "org.kde.plasmashell"
        path: "/PlasmaShell"
        iface: "org.kde.PlasmaShell"
        // Plasma antepone "dbus" al nombre de cada señal.
        function dbuswallpaperChanged(screen) { if (root.following) settle.restart(); }
    }

    Process { id: viewer; command: root.command(["preview", root.data]) }

    Connections {
        target: Config
        function onReady() { file.reload(); }
    }
    FileView {
        id: file
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/atolon/lock.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: if (root.following) settle.restart()

        JsonAdapter {
            id: adapter
            property bool enabled: false
            property bool pending: false
            property string error: ""
        }
    }
}

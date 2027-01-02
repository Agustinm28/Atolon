//@ pragma UseQApplication
// El lanzador ajusta la memoria con esta variable: se vacía para que no pase a las
// apps que se abren desde las tareas. Desktop.run se ocupa del resto.
//@ pragma Env MALLOC_CONF=
import QtQuick
import Quickshell
import Quickshell.Io
import qs.authorization
import qs.config
import qs.bar
import qs.clipboard
import qs.notifications
import qs.osd
import qs.platform.kde
import qs.services
import qs.tiles

ShellRoot {
    // Carga el catálogo al iniciar para que el menú abra completo.
    // El portapapeles tiene que registrar desde el principio, no al abrirlo.
    Component.onCompleted: {
        Apps.list;
        RecentApps.list;
        ClipboardHistory.model;
        WallpaperColors.follow();
        // La primera vez, Atolon se queda con los colores que había.
        PlasmaColors.follow(() => {
            SystemColors.follow();
            SystemLook.follow();
        });
        Session.updateKeys();
        Lock.follow();
        Login.follow();
        Updates.follow();
        PlasmaOsd.follow();
    }

    Variants {
        id: bars
        model: Quickshell.screens.filter(s => Config.bar.screens.length === 0 || Config.bar.screens.includes(s.name))

        Bar {}
    }

    PopupStack {}
    Osd {}
    Authorization {}

    LazyLoader {
        active: ShellState.clipboardScreen !== ""
        ClipboardPanel { screen: Quickshell.screens.find(s => s.name === ShellState.clipboardScreen) ?? Quickshell.screens[0] }
    }

    LazyLoader {
        active: ShellState.tilesScreen !== ""
        TilePicker { screen: Quickshell.screens.find(s => s.name === ShellState.tilesScreen) ?? Quickshell.screens[0] }
    }

    // La bienvenida corre en otro proceso y se conecta mientras está abierta: si se
    // cierra, como sea que termine, la conexión se corta.
    SocketServer {
        id: welcome
        property int guests: 0
        active: true
        path: ShellState.welcomeSocket
        onGuestsChanged: ShellState.welcoming = guests > 0
        handler: Socket {
            // Al cortarse sigue existiendo: cuenta mientras está conectada.
            property bool counted: false
            function count(here: bool): void {
                if (here === counted)
                    return;
                counted = here;
                welcome.guests += here ? 1 : -1;
            }
            onConnectedChanged: count(connected)
            Component.onCompleted: count(connected)
            Component.onDestruction: count(false)
        }
    }

    // La bienvenida, una sola vez y con la barra ya a la vista.
    Timer {
        running: Config.fresh
        interval: 1200
        onTriggered: Desktop.openAtolonSettings("welcome")
    }

    // Da tiempo a guardar la configuración y a responder el comando.
    Timer {
        id: quitTimer
        interval: 300
        onTriggered: Desktop.returnNotifications()
    }

    // Uso: qs ipc -p <ruta> call atolon theme sand
    IpcHandler {
        target: "atolon"

        function theme(name: string): string {
            if (!/^[\w-]+$/.test(name))
                return I18n.tr("Nombre de tema no válido: ") + name;
            Config.theme = name;
            return Theme.found ? "ok" : I18n.tr("No existe el tema: ") + name;
        }

        function mode(name: string): string {
            return Config.setBarOption("mode", name, Config.modes);
        }

        function position(name: string): string {
            return Config.setBarOption("position", name, Config.positions);
        }

        // Pensado para un atajo de teclado: abre el menú en el monitor activo.
        function menu(): void {
            Desktop.withActiveOutput(name => {
                const names = bars.model.map(s => s.name);
                if (names.length > 0)
                    ShellState.toggleMenu(names.includes(name) ? name : names[0]);
            });
        }

        function clipboard(): void {
            Desktop.withActiveOutput(name => ShellState.toggleClipboard(name));
        }

        // Diseños para acomodar la ventana activa.
        function tiles(): void {
            Desktop.withActiveOutput(name => ShellState.toggleTiles(name));
        }

        // Reemplaza las notificaciones de Plasma o se las devuelve.
        function notifications(enabled: bool): string {
            if (Config.notifications.enabled === enabled)
                return I18n.tr("Sin cambios");
            if (!enabled && Session.replaced)
                return I18n.tr("Plasma no puede recibirlas sin su panel");
            Config.notifications.enabled = enabled;
            if (enabled)
                Qt.callLater(Desktop.takeNotifications);
            else
                quitTimer.start();
            return enabled ? I18n.tr("Atolon recibe las notificaciones; Plasma se reinicia") : I18n.tr("Atolon y Plasma se reinician");
        }

        function settings(): void {
            Desktop.openAtolonSettings("");
        }

        function autohide(enabled: bool): string {
            Config.bar.autohide = enabled;
            return "ok";
        }
    }
}

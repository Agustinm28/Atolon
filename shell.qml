//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.bar
import qs.notifications
import qs.platform.kde
import qs.services

ShellRoot {
    // Carga el catálogo al iniciar para que el menú abra completo.
    Component.onCompleted: Apps.list

    Variants {
        id: bars
        model: Quickshell.screens.filter(s => Config.bar.screens.length === 0 || Config.bar.screens.includes(s.name))

        Bar {}
    }

    PopupStack {}

    // Da tiempo a guardar la configuración y a responder el comando.
    Timer {
        id: quitTimer
        interval: 300
        onTriggered: Desktop.returnNotifications()
    }

    // Uso: qs ipc -p <ruta> call atolon theme minimal
    IpcHandler {
        target: "atolon"

        function theme(name: string): string {
            if (!/^[\w-]+$/.test(name))
                return "Nombre de tema no válido: " + name;
            Config.theme = name;
            return Theme.found ? "ok" : "No existe el tema: " + name;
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

        // Reemplaza las notificaciones de Plasma o se las devuelve.
        function notifications(enabled: bool): string {
            if (Config.notifications.enabled === enabled)
                return "Sin cambios";
            if (!enabled && Session.replaced)
                return "Plasma no puede recibirlas sin su panel";
            Config.notifications.enabled = enabled;
            if (enabled)
                Qt.callLater(Desktop.takeNotifications);
            else
                quitTimer.start();
            return enabled ? "Atolon recibe las notificaciones; Plasma se reinicia" : "Atolon y Plasma se reinician";
        }

        function settings(): void {
            Desktop.openAtolonSettings();
        }

        function autohide(enabled: bool): string {
            Config.bar.autohide = enabled;
            return "ok";
        }
    }
}

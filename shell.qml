//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.bar

ShellRoot {
    Variants {
        model: Quickshell.screens.filter(s => Config.bar.screens.length === 0 || Config.bar.screens.includes(s.name))

        Bar {}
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

        function autohide(enabled: bool): string {
            Config.bar.autohide = enabled;
            return "ok";
        }
    }
}

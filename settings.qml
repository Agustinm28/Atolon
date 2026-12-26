//@ pragma AppId atolon-settings
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.settings

// Ventana de configuración. Corre en su propio proceso y comparte con la barra
// el archivo de configuración, que ambos recargan en vivo.
ShellRoot {
    FloatingWindow {
        id: window
        title: "Configuración de Atolon"
        implicitWidth: 960
        implicitHeight: 700
        minimumSize: Qt.size(720, 480)
        color: Qt.rgba(Theme.popup.r, Theme.popup.g, Theme.popup.b, 1)
        onClosed: Qt.quit()

        SettingsView { anchors.fill: parent }
    }

    IpcHandler {
        target: "settings"

        // Volver a mostrarla es la forma de traerla al frente.
        function open(): void {
            window.visible = false;
            window.visible = true;
        }
    }
}

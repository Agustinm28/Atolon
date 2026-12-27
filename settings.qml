//@ pragma AppId atolon-settings
// El lanzador ajusta la memoria con esta variable; no debe pasar a otros programas.
//@ pragma Env MALLOC_CONF=
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.platform.kde
import qs.settings

// Ventana de configuración. Corre en su propio proceso y comparte con la barra
// el archivo de configuración, que ambos recargan en vivo.
ShellRoot {
    FloatingWindow {
        id: window
        title: I18n.tr("Configuración de Atolon")
        implicitWidth: 960
        implicitHeight: 700
        minimumSize: Qt.size(720, 480)
        color: Qt.rgba(Theme.popup.r, Theme.popup.g, Theme.popup.b, 1)
        // Sin la ventana nadie podría confirmar un cambio de pantallas.
        onClosed: {
            Displays.revert();
            Qt.quit();
        }

        SettingsView {
            id: view
            anchors.fill: parent
            Component.onCompleted: show(Quickshell.env("ATOLON_PAGE") ?? "")
        }
    }

    IpcHandler {
        target: "settings"

        // Volver a mostrarla es la forma de traerla al frente.
        function open(page: string): void {
            view.show(page);
            window.visible = false;
            window.visible = true;
        }
    }
}

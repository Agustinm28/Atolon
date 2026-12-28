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
        minimumSize: Qt.size(720, 480)
        color: Qt.rgba(Theme.popup.r, Theme.popup.g, Theme.popup.b, 1)
        // Sin la ventana nadie podría confirmar un cambio de pantallas.
        // Se muestra recién con el tamaño leído.
        visible: false
        function start(): void {
            restore();
            visible = true;
        }

        // Vuelve al último tamaño, entre el mínimo y el del monitor más grande.
        function restore(): void {
            const screens = Quickshell.screens;
            implicitWidth = Math.max(minimumSize.width, Math.min(saved.width, Math.max(...screens.map(s => s.width))));
            implicitHeight = Math.max(minimumSize.height, Math.min(saved.height, Math.max(...screens.map(s => s.height))));
            maximized = saved.maximized;
        }
        // Maximizada, conserva el tamaño que tenía antes. Minimizada no cambia nada:
        // al abrirla de nuevo tiene que verse.
        function remember(): void {
            settle.stop();
            if (minimized || fullscreen)
                return;
            saved.maximized = maximized;
            if (!maximized && width >= minimumSize.width && height >= minimumSize.height) {
                saved.width = width;
                saved.height = height;
            }
            place.writeAdapter();
        }
        onWidthChanged: settle.restart()
        onHeightChanged: settle.restart()
        onMaximizedChanged: settle.restart()
        // Espera a que termine de estirarse o de maximizarse.
        Timer { id: settle; interval: 400; onTriggered: window.remember() }

        FileView {
            id: place
            path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/atolon/settings-window.json"
            blockLoading: true
            blockWrites: true
            printErrors: false
            onLoaded: Qt.callLater(window.start)
            onLoadFailed: Qt.callLater(window.start)
            JsonAdapter {
                id: saved
                property int width: 960
                property int height: 700
                property bool maximized: false
            }
        }

        onClosed: {
            if (settle.running)
                remember();
            Displays.revert();
            Qt.quit();
        }

        // La bienvenida reemplaza a las páginas hasta que se cierra.
        property bool welcome: Quickshell.env("ATOLON_PAGE") === "welcome"
        Loader {
            anchors.fill: parent
            active: window.welcome
            sourceComponent: WelcomeView {
                onMore: window.welcome = false
                onFinished: {
                    window.remember();
                    Qt.quit();
                }
            }
        }

        SettingsView {
            id: view
            visible: !window.welcome
            anchors.fill: parent
            Component.onCompleted: show(Quickshell.env("ATOLON_PAGE") ?? "")
        }
    }

    IpcHandler {
        target: "settings"

        // Volver a mostrarla es la forma de traerla al frente.
        function open(page: string): void {
            window.welcome = page === "welcome";
            view.show(page);
            window.remember();
            window.visible = false;
            window.restore();
            window.visible = true;
        }
    }
}

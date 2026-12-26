pragma Singleton
import QtQuick
import Quickshell

// Estado compartido entre barras. Solo hay un panel abierto a la vez.
Singleton {
    // Nombre del monitor que muestra el menú; vacío: cerrado.
    property string menuScreen: ""

    function toggleMenu(screen: string): void {
        clipboardScreen = "";
        menuScreen = menuScreen === screen ? "" : screen;
    }

    // Igual, para el historial del portapapeles.
    property string clipboardScreen: ""

    function toggleClipboard(screen: string): void {
        menuScreen = "";
        clipboardScreen = clipboardScreen === screen ? "" : screen;
    }
}

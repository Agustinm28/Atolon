pragma Singleton
import QtQuick
import Quickshell

// Estado compartido entre barras. Solo hay un menú abierto a la vez.
Singleton {
    // Nombre del monitor que muestra el menú; vacío: cerrado.
    property string menuScreen: ""

    function toggleMenu(screen: string): void {
        menuScreen = menuScreen === screen ? "" : screen;
    }
}

pragma Singleton
import QtQuick
import Quickshell

// Estado compartido entre barras. Solo hay un panel abierto a la vez, sea un
// popup de la barra, el menú o el portapapeles.
Singleton {
    id: root

    // La bienvenida está abierta: la barra queda a la vista para ver los cambios.
    property bool welcoming: false
    readonly property string welcomeSocket: Quickshell.env("XDG_RUNTIME_DIR") + "/atolon-welcome.sock"

    // Monitor que muestra el menú, el portapapeles o los diseños; vacío: cerrado.
    property string menuScreen: ""
    property string clipboardScreen: ""
    property string tilesScreen: ""
    // Popup de la barra que está abierto.
    property var popup: null
    // Barras por monitor, para que los paneles les dejen pasar los clics.
    property var bars: ({})

    // Cuándo se cerró el último panel de pantalla completa, que retiene el
    // teclado un instante más.
    property double coveredAt: 0

    function closeAll(): void {
        if (menuScreen !== "" || clipboardScreen !== "" || tilesScreen !== "")
            coveredAt = Date.now();
        const last = popup;
        popup = null;
        if (last)
            last.open = false;
        menuScreen = "";
        clipboardScreen = "";
        tilesScreen = "";
    }
    function toggleMenu(screen: string): void {
        const next = menuScreen === screen ? "" : screen;
        closeAll();
        menuScreen = next;
    }
    function toggleClipboard(screen: string): void {
        const next = clipboardScreen === screen ? "" : screen;
        closeAll();
        clipboardScreen = next;
    }
    function toggleTiles(screen: string): void {
        const next = tilesScreen === screen ? "" : screen;
        closeAll();
        tilesScreen = next;
    }
    // Indica si conviene esperar a que se libere el teclado antes de mostrarlo.
    function popupOpened(item: var): bool {
        if (popup !== item) {
            closeAll();
            popup = item;
        }
        return Date.now() - coveredAt < 60;
    }
    function popupClosed(item: var): void {
        if (popup === item)
            popup = null;
    }
    function setBar(screen: string, bar: var): void {
        const next = Object.assign({}, bars);
        if (bar)
            next[screen] = bar;
        else
            delete next[screen];
        bars = next;
    }
}

pragma Singleton
import QtQuick
import Quickshell

// Diseños para acomodar ventanas, para el selector y su configuración. Cada zona
// es [x, y, ancho, alto] en fracciones de la pantalla.
Singleton {
    readonly property var list: [
        { id: "halves", zones: [[0, 0, 1 / 2, 1], [1 / 2, 0, 1 / 2, 1]] },
        { id: "wide", zones: [[0, 0, 2 / 3, 1], [2 / 3, 0, 1 / 3, 1]] },
        { id: "thirds", zones: [[0, 0, 1 / 3, 1], [1 / 3, 0, 1 / 3, 1], [2 / 3, 0, 1 / 3, 1]] },
        { id: "stack", zones: [[0, 0, 1 / 2, 1], [1 / 2, 0, 1 / 2, 1 / 2], [1 / 2, 1 / 2, 1 / 2, 1 / 2]] },
        { id: "quarters", zones: [[0, 0, 1 / 2, 1 / 2], [1 / 2, 0, 1 / 2, 1 / 2], [0, 1 / 2, 1 / 2, 1 / 2], [1 / 2, 1 / 2, 1 / 2, 1 / 2]] },
        { id: "center", zones: [[0, 0, 1 / 4, 1], [1 / 4, 0, 1 / 2, 1], [3 / 4, 0, 1 / 4, 1]] }
    ]
    readonly property var shown: list.filter(l => !Array.from(Config.tiles.hidden).includes(l.id))

    // Siempre queda al menos un diseño.
    function toggle(id: string): void {
        const hidden = Array.from(Config.tiles.hidden);
        if (hidden.includes(id))
            Config.tiles.hidden = hidden.filter(h => h !== id);
        else if (shown.length > 1)
            Config.tiles.hidden = hidden.concat([id]);
    }
}

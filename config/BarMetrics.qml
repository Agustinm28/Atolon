pragma Singleton
import QtQuick
import Quickshell

// Medidas de la barra, en píxeles lógicos. Todo sale del grosor para mantener las
// proporciones: con 48 da botones de 40, íconos de 26 y símbolos de 20 cada 32.
// Un valor propio en la configuración reemplaza solo esa medida.
Singleton {
    readonly property var own: Config.bar

    readonly property int thickness: Math.max(32, own.thickness)
    readonly property int item: own.itemSize > 0 ? Math.max(20, Math.min(thickness - 4, own.itemSize)) : thickness - 2 * Math.round(thickness / 11)
    readonly property int icon: Math.min(item, own.iconSize > 0 ? own.iconSize : 2 * Math.round(item * 0.315))
    // Símbolos de red, volumen, bandeja y notificaciones.
    readonly property int glyph: Math.min(item, own.glyphSize > 0 ? own.glyphSize : 2 * Math.round(item / 4))
    // Los símbolos traen un margen propio que los íconos de las apps no tienen.
    readonly property int trayIcon: 2 * Math.round(glyph * 0.4)
    // Ancho de los botones angostos del área de sistema.
    readonly property int slot: Math.max(glyph + 4, 4 * Math.round(item * 0.175))
    readonly property int gap: Math.max(0, own.spacing)
    // El reloj ocupa dos líneas.
    readonly property int text: Math.min(Math.floor((thickness - 2) / 2.45),
        own.fontSize > 0 ? own.fontSize : Theme.fontSize + Math.max(-1, Math.min(3, Math.round((item - 40) / 8))))
}

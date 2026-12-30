import QtQuick
import org.kde.layershell as LayerShell

// Un monitor recibe el teclado solo mientras se usa. Va aparte porque el módulo
// puede faltar: sin él, SDDM decide a cuál va.
Item {
    id: root
    property bool used: false
    readonly property var surface: Window.window
    function apply(): void {
        if (surface)
            surface.LayerShell.Window.keyboardInteractivity = used ? LayerShell.Window.KeyboardInteractivityOnDemand : LayerShell.Window.KeyboardInteractivityNone;
    }
    onUsedChanged: apply()
    onSurfaceChanged: apply()
}

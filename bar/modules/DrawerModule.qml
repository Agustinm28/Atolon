import QtQuick
import qs.components
import qs.config
import qs.tray

// Un módulo de la barra dentro del drawer de la bandeja.
Pressable {
    id: root

    property string module: ""
    readonly property string title: ({ clipboard: I18n.tr("Portapapeles"), battery: I18n.tr("Baterías"), keyboard: I18n.tr("Idioma del teclado") })[module] ?? ""

    width: 40
    height: 40
    dragTarget: handle
    Item { id: handle }

    ModuleFace { anchors.fill: parent; module: root.module }
    KeyboardWheel { enabled: root.module === "keyboard" }
}

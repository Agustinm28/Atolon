import QtQuick
import QtQuick.Dialogs
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.platform.kde

// Ícono del botón de inicio: algunos sugeridos, un archivo o un nombre.
Group {
    id: root

    readonly property string current: Config.menu.icon || "atolon"
    // Logo de la distribución, según /etc/os-release.
    readonly property string distro: (release.text().match(/^LOGO="?([^"\n]+)"?$/m) ?? [])[1] ?? ""
    readonly property var suggested: ["atolon"]
        .concat(distro && Quickshell.iconPath(distro, true) ? [distro] : [])
        .concat(["symbol:grid_view", "symbol:apps", "symbol:window", "symbol:blur_on", "symbol:hexagon", "symbol:rocket_launch", "symbol:bolt", "start-here-kde"])
    readonly property bool custom: !suggested.includes(current)

    title: I18n.tr("Botón de inicio")

    FileView { id: release; path: "/etc/os-release"; blockLoading: true; printErrors: false }
    // El selector se crea al usarlo: carga el diálogo de archivos del sistema.
    Loader {
        id: picker
        active: false
        sourceComponent: FileDialog {
            title: I18n.tr("Elegir el ícono de inicio")
            nameFilters: [I18n.tr("Imágenes (*.svg *.png *.jpg *.jpeg *.webp *.ico)")]
            onAccepted: Config.menu.icon = decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, ""))
        }
    }

    component Swatch: Pressable {
        property string name: ""
        width: 44
        height: 44
        filled: true
        border.width: root.current === name ? 2 : 0
        border.color: Theme.accent
        onClicked: Config.menu.icon = name
        LauncherIcon { anchors.centerIn: parent; name: parent.name; size: 26 }
    }

    Flow {
        x: 16
        width: parent.width - 32
        topPadding: 12
        bottomPadding: 8
        spacing: 8
        Repeater {
            model: root.suggested
            Swatch { required property string modelData; name: modelData }
        }
        Swatch { visible: root.custom; name: root.current }
    }
    Option {
        title: I18n.tr("Usar una imagen propia")
        note: I18n.tr("SVG, PNG o JPG; mejor si es cuadrada")
        ActionButton {
            text: I18n.tr("Elegir archivo")
            onClicked: {
                picker.active = true;
                picker.item.open();
            }
        }
    }
    TextOption {
        title: I18n.tr("Otro ícono")
        note: I18n.tr("Nombre de un ícono del sistema, o symbol: y uno de Material Symbols")
        placeholder: "symbol:home"
        value: root.current
        accepts: text => /^symbol:\w+$/.test(text) || text === "atolon" || text.startsWith("/") || Quickshell.iconPath(text, true) !== ""
        onEdited: v => Config.menu.icon = v
    }
}

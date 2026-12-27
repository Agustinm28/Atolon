import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import qs.components
import qs.config
import qs.platform.kde

Column {
    id: root

    readonly property var names: {
        const found = [];
        // Si la carpeta no existe, el modelo lista la carpeta actual.
        const read = (model, dir) => {
            for (let i = 0; i < model.count; i++) {
                const name = model.get(i, "fileBaseName");
                if (model.get(i, "filePath") === dir + "/" + name + ".json")
                    found.push(name);
            }
        };
        read(bundled, Quickshell.shellPath("themes"));
        read(custom, Config.dir + "/themes");
        // Los de Atolon van primero, en este orden. Los ajustes de temas que ya no existen no se listan.
        const own = ["atolon", "glass", "sand"];
        const rest = found.filter(n => /^[\w-]+$/.test(n) && !own.includes(n) && !Config.retired.includes(n)).sort();
        return own.concat(Array.from(new Set(rest)));
    }
    readonly property bool customized: Theme.custom !== null && Object.keys(Theme.custom).length > 0
    readonly property real alpha: Theme.background.a

    // Cambia la transparencia sin tocar el color.
    function withAlpha(c: color, a: real): string {
        const hex = v => Math.round(v * 255).toString(16).padStart(2, "0");
        return "#" + hex(a) + hex(c.r) + hex(c.g) + hex(c.b);
    }

    width: parent ? parent.width : 0
    spacing: 20

    FolderListModel { id: bundled; folder: "file://" + Quickshell.shellPath("themes"); nameFilters: ["*.json"]; showDirs: false }
    FolderListModel { id: custom; folder: "file://" + Config.dir + "/themes"; nameFilters: ["*.json"]; showDirs: false }

    Grid {
        id: cards
        columns: 3
        spacing: 14
        Repeater {
            model: root.names
            ThemeCard {
                required property string modelData
                name: modelData
                width: (root.width - 28) / 3
            }
        }
    }

    Group {
        title: I18n.tr("Colores")
        ColorOption {
            title: I18n.tr("Color de la interfaz")
            note: I18n.tr("Barra, menús y paneles")
            dialogTitle: I18n.tr("Elegir el color de la interfaz")
            colors: ["#3f6d94", "#2f8577", "#4c8554", "#96713a", "#a04a45", "#8a4a78", "#6a55a8", "#808080"]
            shown: value => {
                const c = Qt.color(Theme.recolored(Theme.tokens, value).popup);
                // Más vivo que el fondo real, que de tan oscuro o claro no se distinguiría.
                return value ? Qt.hsla(Math.max(0, c.hslHue), c.hslSaturation, c.hslLightness < 0.5 ? 0.34 : 0.78, 1) : Qt.rgba(c.r, c.g, c.b, 1);
            }
            current: Config.color
            onPicked: v => Config.color = v
        }
        ColorOption {
            title: I18n.tr("Color de acento")
            note: I18n.tr("Botones, controles y lo que está activo")
            dialogTitle: I18n.tr("Elegir el color de acento")
            colors: ["#7fe0d4", "#8ab4f8", "#aba0e6", "#d9a0e6", "#f28bb0", "#ff9a8b", "#f2c879", "#8bd48b", "#b8c0cc"]
            shown: value => Theme.fitted(value || Theme.tokens.accent, Theme.text)
            current: Config.accent
            onPicked: v => Config.accent = v
        }
    }

    Group {
        title: I18n.tr("Idioma")
        Option {
            title: I18n.tr("Idioma de Atolon")
            Choice {
                options: [{ value: "", text: I18n.tr("Del sistema") }].concat(I18n.languages)
                current: Config.language
                onPicked: v => Config.language = v
            }
        }
    }

    Group {
        title: I18n.tr("Apps y ventanas")
        SwitchOption {
            title: I18n.tr("Usar los colores de Atolon")
            note: SystemColors.busy ? I18n.tr("Aplicando los cambios…")
                : SystemColors.active ? I18n.tr("Siguen al tema y al acento. Al apagarlo vuelven los colores que tenías")
                : I18n.tr("En las apps y los bordes de las ventanas. Tus colores actuales se guardan")
            enabled: !SystemColors.busy
            checked: SystemColors.active
            onToggled: v => SystemColors.set(v)
        }
        Label {
            visible: SystemColors.error !== "" && !SystemColors.busy
            x: 16
            width: parent.width - 32
            bottomPadding: 12
            text: I18n.tr("No se pudo completar: ") + I18n.error(SystemColors.error)
            color: Theme.attention
            wrapMode: Text.Wrap
            maximumLineCount: 4
        }
    }

    Group {
        title: I18n.tr("Ajustes de este tema")
        NumberOption {
            title: I18n.tr("Opacidad de la barra")
            from: 0; to: 100; step: 5; unit: I18n.tr(" %")
            value: Math.round(root.alpha * 100)
            onChanged: v => Theme.setToken("background", root.withAlpha(Theme.tokens.background, v / 100))
        }
        NumberOption {
            title: I18n.tr("Opacidad de menús y paneles")
            from: 40; to: 100; step: 5; unit: I18n.tr(" %")
            value: Math.round(Theme.popup.a * 100)
            onChanged: v => Theme.setToken("popup", root.withAlpha(Theme.tokens.popup, v / 100))
        }
        SwitchOption {
            title: I18n.tr("Desenfoque del fondo")
            note: I18n.tr("Se nota cuando hay transparencia")
            checked: Theme.blur
            onToggled: v => Theme.setToken("blur", v)
        }
        Option {
            title: I18n.tr("Marca de las ventanas abiertas")
            Choice {
                options: [{ value: "dot", text: I18n.tr("Puntos") }, { value: "line", text: I18n.tr("Línea") }]
                current: Theme.indicator
                onPicked: v => Theme.setToken("indicator", v)
            }
        }
        NumberOption {
            title: I18n.tr("Resaltado con el acento")
            note: I18n.tr("Tiñe lo que está activo o abierto")
            to: 40; step: 2; unit: I18n.tr(" %"); zero: I18n.tr("Neutro")
            value: Math.round(Theme.tint * 100)
            onChanged: v => Theme.setToken("tint", v / 100)
        }
        NumberOption {
            title: I18n.tr("Bordes redondeados")
            to: 28; unit: " px"
            value: Theme.radius
            onChanged: v => Theme.setToken("radius", v)
        }
        NumberOption {
            title: I18n.tr("Redondeo de botones")
            to: 20; unit: " px"
            value: Theme.radiusSmall
            onChanged: v => Theme.setToken("radiusSmall", v)
        }
        NumberOption {
            title: I18n.tr("Tamaño del texto")
            from: 10; to: 16; unit: " px"
            value: Theme.fontSize
            onChanged: v => Theme.setToken("fontSize", v)
        }
        TextOption {
            title: I18n.tr("Tipografía")
            value: Theme.fontFamily
            accepts: text => Qt.fontFamilies().includes(text)
            onEdited: v => Theme.setToken("fontFamily", v)
        }
        NumberOption {
            title: I18n.tr("Duración de las animaciones")
            to: 500; step: 20; unit: " ms"; zero: I18n.tr("Sin animar")
            value: Theme.animation
            onChanged: v => Theme.setToken("animation", v)
        }
        NumberOption {
            title: I18n.tr("Velocidad de desplazamiento")
            note: I18n.tr("De la rueda y del panel táctil, en los menús y paneles de Atolon")
            from: 50; to: 300; step: 10; unit: I18n.tr(" %")
            value: Math.round(Config.scroll.speed * 100)
            onChanged: v => Config.scroll.speed = v / 100
        }
        Option {
            title: I18n.tr("Restablecer el tema")
            note: I18n.tr("Quita los ajustes que hiciste sobre este tema")
            opacity: root.customized ? 1 : 0.5
            Pressable {
                width: 110
                height: 34
                filled: true
                enabled: root.customized
                onClicked: Theme.resetTokens()
                Label { anchors.centerIn: parent; text: I18n.tr("Restablecer") }
            }
        }
    }
}

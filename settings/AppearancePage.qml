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
        return Array.from(new Set(found)).filter(n => /^[\w-]+$/.test(n)).sort();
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
        title: "Color de acento"
        Option {
            title: "Color"
            note: Config.accent ? "Reemplaza al del tema" : "El que define el tema"
            Row {
                spacing: 8
                Repeater {
                    model: ["", "#d9a0e6", "#8ab4f8", "#7fe0d4", "#8bd48b", "#f2c879", "#f29b7f", "#f28bb0", "#b8c0cc"]
                    Rectangle {
                        id: swatch
                        required property string modelData
                        width: 26
                        height: 26
                        radius: 13
                        color: modelData || Theme.tokens.accent
                        border.width: Config.accent === modelData ? 3 : 0
                        border.color: Theme.text
                        Symbol { anchors.centerIn: parent; visible: swatch.modelData === ""; text: "format_color_reset"; font.pixelSize: 16; color: "#1b1b1b" }
                        MouseArea { anchors.fill: parent; onClicked: Config.accent = swatch.modelData }
                    }
                }
            }
        }
        TextOption {
            title: "Otro color"
            note: "En formato #RRGGBB"
            fieldWidth: 120
            placeholder: "#RRGGBB"
            value: Config.accent
            accepts: text => text === "" || /^#[0-9a-fA-F]{6}$/.test(text)
            onEdited: v => Config.accent = v
        }
    }

    Group {
        title: "Apps y ventanas"
        SwitchOption {
            title: "Usar los colores de Atolon"
            note: SystemColors.busy ? "Aplicando los cambios…"
                : SystemColors.active ? "Siguen al tema y al acento. Al apagarlo vuelven los colores que tenías"
                : "En las apps y los bordes de las ventanas. Tus colores actuales se guardan"
            enabled: !SystemColors.busy
            checked: SystemColors.active
            onToggled: v => SystemColors.set(v)
        }
        Label {
            visible: SystemColors.error !== "" && !SystemColors.busy
            x: 16
            width: parent.width - 32
            bottomPadding: 12
            text: "No se pudo completar: " + SystemColors.error
            color: Theme.attention
            wrapMode: Text.Wrap
            maximumLineCount: 4
        }
    }

    Group {
        title: "Ajustes de este tema"
        NumberOption {
            title: "Opacidad de la barra"
            from: 0; to: 100; step: 5; unit: " %"
            value: Math.round(root.alpha * 100)
            onChanged: v => Theme.setToken("background", root.withAlpha(Theme.background, v / 100))
        }
        NumberOption {
            title: "Opacidad de menús y paneles"
            from: 40; to: 100; step: 5; unit: " %"
            value: Math.round(Theme.popup.a * 100)
            onChanged: v => Theme.setToken("popup", root.withAlpha(Theme.popup, v / 100))
        }
        SwitchOption {
            title: "Desenfoque del fondo"
            note: "Se nota cuando hay transparencia"
            checked: Theme.blur
            onToggled: v => Theme.setToken("blur", v)
        }
        NumberOption {
            title: "Bordes redondeados"
            to: 28; unit: " px"
            value: Theme.radius
            onChanged: v => Theme.setToken("radius", v)
        }
        NumberOption {
            title: "Redondeo de botones"
            to: 20; unit: " px"
            value: Theme.radiusSmall
            onChanged: v => Theme.setToken("radiusSmall", v)
        }
        NumberOption {
            title: "Tamaño de los íconos"
            from: 16; to: 40; unit: " px"
            value: Theme.iconSize
            onChanged: v => Theme.setToken("iconSize", v)
        }
        NumberOption {
            title: "Tamaño del texto"
            from: 10; to: 16; unit: " px"
            value: Theme.fontSize
            onChanged: v => Theme.setToken("fontSize", v)
        }
        TextOption {
            title: "Tipografía"
            value: Theme.fontFamily
            accepts: text => Qt.fontFamilies().includes(text)
            onEdited: v => Theme.setToken("fontFamily", v)
        }
        NumberOption {
            title: "Duración de las animaciones"
            to: 500; step: 20; unit: " ms"; zero: "Sin animar"
            value: Theme.animation
            onChanged: v => Theme.setToken("animation", v)
        }
        NumberOption {
            title: "Velocidad de desplazamiento"
            note: "De la rueda y del panel táctil, en los menús y paneles de Atolon"
            from: 50; to: 300; step: 10; unit: " %"
            value: Math.round(Config.scroll.speed * 100)
            onChanged: v => Config.scroll.speed = v / 100
        }
        Option {
            title: "Restablecer el tema"
            note: "Quita los ajustes que hiciste sobre este tema"
            opacity: root.customized ? 1 : 0.5
            Pressable {
                width: 110
                height: 34
                filled: true
                enabled: root.customized
                onClicked: Theme.resetTokens()
                Label { anchors.centerIn: parent; text: "Restablecer" }
            }
        }
    }
}

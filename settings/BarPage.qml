import QtQuick
import Quickshell
import qs.components
import qs.config

Column {
    id: root

    width: parent ? parent.width : 0
    spacing: 20

    Group {
        title: "Forma y lugar"
        Option {
            title: "Forma"
            Choice {
                options: [{ value: "pill", text: "Píldora" }, { value: "islands", text: "Islas" }, { value: "full", text: "Completa" }]
                current: Config.bar.mode
                onPicked: v => Config.bar.mode = v
            }
        }
        Option {
            title: "Posición"
            Choice {
                options: [{ value: "bottom", text: "Abajo" }, { value: "top", text: "Arriba" }, { value: "left", text: "Izquierda" }, { value: "right", text: "Derecha" }]
                current: Config.bar.position
                onPicked: v => Config.bar.position = v
            }
        }
        NumberOption {
            visible: Config.bar.mode === "pill"
            title: "Largo"
            note: "Cuánto ocupa del borde de la pantalla"
            to: 100; step: 5; unit: " %"; zero: "Ajustado"
            value: Math.round(Config.bar.length * 100)
            onChanged: v => Config.bar.length = v / 100
        }
        NumberOption {
            title: "Grosor"
            from: 36; to: 72; step: 2; unit: " px"
            value: Config.bar.thickness
            onChanged: v => Config.bar.thickness = v
        }
        NumberOption {
            visible: Config.bar.mode !== "full"
            title: "Separación del borde"
            to: 32; unit: " px"
            value: Config.bar.margin
            onChanged: v => Config.bar.margin = v
        }
    }

    Group {
        title: "Autoocultado"
        SwitchOption {
            title: "Ocultar automáticamente"
            note: "Aparece al llevar el puntero al borde"
            checked: Config.bar.autohide
            onToggled: v => Config.bar.autohide = v
        }
        NumberOption {
            visible: Config.bar.autohide
            title: "Espera antes de ocultarse"
            from: 100; to: 2000; step: 50; unit: " ms"
            value: Config.bar.hideDelay
            onChanged: v => Config.bar.hideDelay = v
        }
    }

    Group {
        title: "Monitores"
        visible: Quickshell.screens.length > 1
        SwitchOption {
            title: "Mostrar en todos"
            checked: Config.bar.screens.length === 0
            // Siempre queda al menos un monitor con barra.
            onToggled: v => Config.bar.screens = v ? [] : [Quickshell.screens[0].name]
        }
        Repeater {
            model: Config.bar.screens.length > 0 ? Quickshell.screens : []
            SwitchOption {
                required property var modelData
                title: modelData.name
                note: (modelData.model || "") + "  " + modelData.width + " × " + modelData.height
                checked: Array.from(Config.bar.screens).includes(modelData.name)
                onToggled: v => {
                    const rest = Array.from(Config.bar.screens).filter(n => n !== modelData.name);
                    if (v || rest.length > 0)
                        Config.bar.screens = v ? rest.concat([modelData.name]) : rest;
                }
            }
        }
    }

    Group {
        title: "Ventanas"
        SwitchOption {
            title: "Solo las del escritorio actual"
            checked: Config.tasks.onlyCurrentDesktop
            onToggled: v => Config.tasks.onlyCurrentDesktop = v
        }
        SwitchOption {
            title: "Solo las de cada monitor"
            checked: Config.tasks.onlyCurrentScreen
            onToggled: v => Config.tasks.onlyCurrentScreen = v
        }
    }
}

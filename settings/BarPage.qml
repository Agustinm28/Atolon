import QtQuick
import Quickshell
import qs.components
import qs.config

Column {
    id: root

    // Medida de la barra; el mínimo del control la deja en automático.
    component SizeOption: NumberOption {
        required property string key
        required property int now
        step: 2
        unit: " px"
        zero: "Auto (" + now + ")"
        value: Config.bar[key] || from
        onChanged: v => Config.bar[key] = v <= from ? 0 : v
    }
    readonly property bool resized: Config.bar.itemSize > 0 || Config.bar.iconSize > 0 || Config.bar.glyphSize > 0 || Config.bar.fontSize > 0 || Config.bar.spacing !== 4

    width: parent ? parent.width : 0
    spacing: 20

    Group {
        title: I18n.tr("Forma y lugar")
        Option {
            title: I18n.tr("Forma")
            Choice {
                options: [{ value: "pill", text: I18n.tr("Píldora") }, { value: "islands", text: I18n.tr("Islas") }, { value: "full", text: I18n.tr("Completa") }]
                current: Config.bar.mode
                onPicked: v => Config.bar.mode = v
            }
        }
        Option {
            title: I18n.tr("Posición")
            Choice {
                options: [{ value: "bottom", text: I18n.tr("Abajo") }, { value: "top", text: I18n.tr("Arriba") }, { value: "left", text: I18n.tr("Izquierda") }, { value: "right", text: I18n.tr("Derecha") }]
                current: Config.bar.position
                onPicked: v => Config.bar.position = v
            }
        }
        NumberOption {
            visible: Config.bar.mode === "pill"
            title: I18n.tr("Largo")
            note: I18n.tr("Cuánto ocupa del borde de la pantalla")
            to: 100; step: 5; unit: I18n.tr(" %"); zero: I18n.tr("Ajustado")
            value: Math.round(Config.bar.length * 100)
            onChanged: v => Config.bar.length = v / 100
        }
        NumberOption {
            visible: Config.bar.mode !== "full"
            title: I18n.tr("Separación del borde")
            to: 32; unit: " px"
            value: Config.bar.margin
            onChanged: v => Config.bar.margin = v
        }
    }

    Group {
        title: I18n.tr("Tamaño")
        Option {
            title: I18n.tr("Tamaño de la barra")
            note: I18n.tr("Cambia el grosor; lo que esté en automático lo acompaña")
            Choice {
                options: [{ value: 40, text: I18n.tr("Chica") }, { value: 48, text: I18n.tr("Normal") }, { value: 56, text: I18n.tr("Grande") }]
                current: Config.bar.thickness
                onPicked: v => Config.bar.thickness = v
            }
        }
        NumberOption {
            title: I18n.tr("Grosor")
            from: 36; to: 72; step: 2; unit: " px"
            value: Config.bar.thickness
            onChanged: v => Config.bar.thickness = v
        }
        SizeOption { title: I18n.tr("Íconos de las apps"); key: "iconSize"; now: BarMetrics.icon; from: 14; to: 48 }
        SizeOption { title: I18n.tr("Botones"); note: I18n.tr("El fondo que rodea a cada ícono"); key: "itemSize"; now: BarMetrics.item; from: 22; to: 68 }
        SizeOption { title: I18n.tr("Íconos del sistema"); note: I18n.tr("Bandeja, red, volumen y notificaciones"); key: "glyphSize"; now: BarMetrics.glyph; from: 12; to: 32 }
        SizeOption { title: I18n.tr("Texto"); note: I18n.tr("Búsqueda y reloj"); key: "fontSize"; now: BarMetrics.text; from: 8; to: 20; step: 1 }
        NumberOption {
            title: I18n.tr("Separación entre elementos")
            to: 16; unit: " px"
            value: Config.bar.spacing
            onChanged: v => Config.bar.spacing = v
        }
        Option {
            title: I18n.tr("Restablecer los tamaños")
            note: I18n.tr("Vuelve todo a automático, con el grosor actual")
            opacity: root.resized ? 1 : 0.5
            Pressable {
                width: 110
                height: 34
                filled: true
                enabled: root.resized
                onClicked: {
                    for (const key of ["itemSize", "iconSize", "glyphSize", "fontSize"])
                        Config.bar[key] = 0;
                    Config.bar.spacing = 4;
                }
                Label { anchors.centerIn: parent; text: I18n.tr("Restablecer") }
            }
        }
    }

    Group {
        title: I18n.tr("Autoocultado")
        SwitchOption {
            title: I18n.tr("Ocultar automáticamente")
            note: I18n.tr("Aparece al llevar el puntero al borde")
            checked: Config.bar.autohide
            onToggled: v => Config.bar.autohide = v
        }
        NumberOption {
            visible: Config.bar.autohide
            title: I18n.tr("Espera antes de ocultarse")
            from: 100; to: 2000; step: 50; unit: " ms"
            value: Config.bar.hideDelay
            onChanged: v => Config.bar.hideDelay = v
        }
        SwitchOption {
            visible: Config.bar.autohide
            title: I18n.tr("Quedar a la vista si una app pide atención")
            note: I18n.tr("Por ejemplo, para pedir un permiso. La app queda marcada en la barra")
            checked: Config.bar.attention
            onToggled: v => Config.bar.attention = v
        }
    }

    Group {
        title: I18n.tr("Monitores")
        visible: Quickshell.screens.length > 1
        SwitchOption {
            title: I18n.tr("Mostrar en todos")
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
        title: I18n.tr("Ventanas")
        SwitchOption {
            title: I18n.tr("Botón para mostrar el escritorio")
            note: I18n.tr("Una línea al final de la barra. Otro clic vuelve a mostrar las ventanas")
            checked: Config.bar.showDesktop
            onToggled: v => Config.bar.showDesktop = v
        }
        SwitchOption {
            title: I18n.tr("Miniaturas al pasar el puntero")
            note: I18n.tr("Con varias ventanas de una app, permiten elegir cuál ver. Sin ellas, el clic muestra una lista")
            checked: Config.tasks.previews
            onToggled: v => Config.tasks.previews = v
        }
        SwitchOption {
            title: I18n.tr("Mensajes sin leer")
            note: I18n.tr("Un número sobre el ícono de las apps de mensajes y correo")
            checked: Config.tasks.badges
            onToggled: v => Config.tasks.badges = v
        }
        SwitchOption {
            title: I18n.tr("Progreso de copias y descargas")
            checked: Config.tasks.progress
            onToggled: v => Config.tasks.progress = v
        }
        SwitchOption {
            title: I18n.tr("Solo las del escritorio actual")
            checked: Config.tasks.onlyCurrentDesktop
            onToggled: v => Config.tasks.onlyCurrentDesktop = v
        }
        SwitchOption {
            title: I18n.tr("Solo las de cada monitor")
            checked: Config.tasks.onlyCurrentScreen
            onToggled: v => Config.tasks.onlyCurrentScreen = v
        }
    }
}

import QtQuick
import qs.components
import qs.config
import qs.platform.kde

Column {
    id: root

    property date now: new Date()

    width: parent ? parent.width : 0
    spacing: 20

    LauncherOption {}

    Group {
        title: I18n.tr("Menú de aplicaciones")
        NumberOption {
            title: I18n.tr("Ancho")
            from: 480; to: 1200; step: 20; unit: " px"
            value: Config.menu.width
            onChanged: v => Config.menu.width = v
        }
        NumberOption {
            title: I18n.tr("Alto")
            from: 420; to: 1100; step: 20; unit: " px"
            value: Config.menu.height
            onChanged: v => Config.menu.height = v
        }
        NumberOption {
            title: I18n.tr("Columnas")
            from: 3; to: 12
            value: Config.menu.columns
            onChanged: v => Config.menu.columns = v
        }
        NumberOption {
            title: I18n.tr("Filas de agregadas recientemente")
            from: 0; to: 3
            zero: I18n.tr("Oculta")
            value: Config.menu.recentRows
            onChanged: v => Config.menu.recentRows = v
        }
        Option {
            title: I18n.tr("Lista de todas las apps")
            Choice {
                options: [{ value: "grid", text: I18n.tr("Cuadrícula"), icon: "grid_view" }, { value: "list", text: I18n.tr("Lista"), icon: "view_list" }]
                current: Config.menu.view
                onPicked: v => Config.menu.view = v
            }
        }
    }

    Group {
        title: I18n.tr("Portapapeles")
        SwitchOption {
            title: I18n.tr("Guardar imágenes")
            note: I18n.tr("Se aplica al reiniciar Atolon")
            checked: ClipboardHistory.saveImages
            onToggled: v => ClipboardHistory.setOption("SaveImages", v)
        }
        NumberOption {
            title: I18n.tr("Elementos guardados")
            note: I18n.tr("Se aplica al reiniciar Atolon")
            from: 10; to: 200; step: 10
            value: ClipboardHistory.maxItems
            onChanged: v => ClipboardHistory.setOption("MaxClipItems", v)
        }
    }

    Group {
        title: I18n.tr("Reloj y calendario")
        TextOption {
            title: I18n.tr("Formato de la hora")
            note: I18n.tr("Ahora: ") + root.now.toLocaleString(I18n.locale, Config.clock.time)
            value: Config.clock.time
            accepts: text => text.trim() !== ""
            onEdited: v => Config.clock.time = v
        }
        TextOption {
            title: I18n.tr("Formato de la fecha")
            note: I18n.tr("Ahora: ") + root.now.toLocaleString(I18n.locale, Config.clock.date)
            value: Config.clock.date
            accepts: text => text.trim() !== ""
            onEdited: v => Config.clock.date = v
        }
        Option {
            visible: Config.notifications.enabled
            title: I18n.tr("Notificaciones junto al calendario")
            note: I18n.tr("Al hacer clic en el reloj. En pantallas angostas van arriba")
            Choice {
                options: [{ value: "side", text: I18n.tr("Al lado") }, { value: "top", text: I18n.tr("Arriba") }]
                current: Config.notifications.panel
                onPicked: v => Config.notifications.panel = v
            }
        }
        Option {
            visible: Config.notifications.enabled
            title: I18n.tr("Estilo del calendario y las notificaciones")
            Choice {
                options: [{ value: "separate", text: I18n.tr("Separados") }, { value: "joined", text: I18n.tr("Con una línea") }]
                current: Config.notifications.panelStyle
                onPicked: v => Config.notifications.panelStyle = v
            }
        }
        Option {
            title: I18n.tr("La semana empieza el")
            Choice {
                options: [{ value: 1, text: I18n.tr("Lunes") }, { value: 0, text: I18n.tr("Domingo") }]
                current: Config.clock.weekStart
                onPicked: v => Config.clock.weekStart = v
            }
        }
    }
}

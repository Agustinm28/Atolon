import QtQuick
import qs.components
import qs.config
import qs.platform.kde

Column {
    id: root

    property date now: new Date()

    width: parent ? parent.width : 0
    spacing: 20

    Group {
        title: "Menú de aplicaciones"
        NumberOption {
            title: "Ancho"
            from: 480; to: 1200; step: 20; unit: " px"
            value: Config.menu.width
            onChanged: v => Config.menu.width = v
        }
        NumberOption {
            title: "Alto"
            from: 420; to: 1100; step: 20; unit: " px"
            value: Config.menu.height
            onChanged: v => Config.menu.height = v
        }
        NumberOption {
            title: "Columnas"
            from: 3; to: 12
            value: Config.menu.columns
            onChanged: v => Config.menu.columns = v
        }
        Option {
            title: "Lista de todas las apps"
            Choice {
                options: [{ value: "grid", text: "Cuadrícula", icon: "grid_view" }, { value: "list", text: "Lista", icon: "view_list" }]
                current: Config.menu.view
                onPicked: v => Config.menu.view = v
            }
        }
    }

    Group {
        title: "Portapapeles"
        SwitchOption {
            title: "Guardar imágenes"
            note: "Se aplica al reiniciar Atolon"
            checked: ClipboardHistory.saveImages
            onToggled: v => ClipboardHistory.setOption("SaveImages", v)
        }
        NumberOption {
            title: "Elementos guardados"
            note: "Se aplica al reiniciar Atolon"
            from: 10; to: 200; step: 10
            value: ClipboardHistory.maxItems
            onChanged: v => ClipboardHistory.setOption("MaxClipItems", v)
        }
    }

    Group {
        title: "Reloj y calendario"
        TextOption {
            title: "Formato de la hora"
            note: "Ahora: " + Qt.formatDateTime(root.now, Config.clock.time)
            value: Config.clock.time
            accepts: text => text.trim() !== ""
            onEdited: v => Config.clock.time = v
        }
        TextOption {
            title: "Formato de la fecha"
            note: "Ahora: " + Qt.formatDateTime(root.now, Config.clock.date)
            value: Config.clock.date
            accepts: text => text.trim() !== ""
            onEdited: v => Config.clock.date = v
        }
        Option {
            title: "La semana empieza el"
            Choice {
                options: [{ value: 1, text: "Lunes" }, { value: 0, text: "Domingo" }]
                current: Config.clock.weekStart
                onPicked: v => Config.clock.weekStart = v
            }
        }
    }
}

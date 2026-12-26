import QtQuick
import qs.components
import qs.config

Column {
    id: root

    readonly property var info: ({
        launcher: { title: "Botón de inicio", icon: "apps" },
        search: { title: "Buscar", icon: "search" },
        tasks: { title: "Ventanas y apps fijadas", icon: "select_window" },
        tray: { title: "Bandeja", icon: "expand_less" },
        clipboard: { title: "Portapapeles", icon: "content_paste" },
        status: { title: "Red y volumen", icon: "tune" },
        clock: { title: "Reloj", icon: "schedule" }
    })
    readonly property var sections: [
        { key: "start", title: "Inicio" },
        { key: "center", title: "Centro" },
        { key: "end", title: "Final" }
    ]
    readonly property var hidden: Object.keys(info).filter(id => !list("start").concat(list("center"), list("end")).includes(id))

    function list(key: string): var {
        return Array.from(Config.bar[key]);
    }
    function place(id: string, key: string): void {
        for (const s of sections) {
            if (list(s.key).includes(id))
                Config.bar[s.key] = list(s.key).filter(m => m !== id);
        }
        if (key)
            Config.bar[key] = list(key).concat([id]);
    }
    function move(key: string, index: int, delta: int): void {
        const l = list(key);
        const [id] = l.splice(index, 1);
        l.splice(index + delta, 0, id);
        Config.bar[key] = l;
    }

    width: parent ? parent.width : 0
    spacing: 20

    component ModuleRow: OrderRow {
        id: row
        property string module: ""
        property string section: ""
        icon: root.info[module]?.icon ?? "extension"
        title: root.info[module]?.title ?? module
        Choice {
            options: [{ value: "start", text: "Inicio" }, { value: "center", text: "Centro" }, { value: "end", text: "Final" }, { value: "", icon: "visibility_off" }]
            current: row.section
            onPicked: v => root.place(row.module, v)
        }
    }

    Label {
        width: parent.width
        text: "Elegí en qué parte de la barra va cada módulo y en qué orden."
        color: Theme.textMuted
        wrapMode: Text.Wrap
    }
    Repeater {
        model: root.sections
        Group {
            id: group
            required property var modelData
            readonly property var items: root.list(modelData.key)
            title: modelData.title
            Label {
                visible: group.items.length === 0
                x: 16
                height: visible ? 44 : 0
                verticalAlignment: Text.AlignVCenter
                text: "Vacío"
                color: Theme.textMuted
            }
            Repeater {
                model: group.items
                ModuleRow {
                    required property string modelData
                    required property int index
                    module: modelData
                    section: group.modelData.key
                    canUp: index > 0
                    canDown: index < group.items.length - 1
                    onMoved: delta => root.move(group.modelData.key, index, delta)
                }
            }
        }
    }
    Group {
        title: "Ocultos"
        visible: root.hidden.length > 0
        Repeater {
            model: root.hidden
            ModuleRow { required property string modelData; module: modelData; movable: false }
        }
    }
}

import QtQuick
import qs.components
import qs.config

Column {
    id: root

    readonly property var info: ({
        launcher: { title: I18n.tr("Botón de inicio"), icon: "apps" },
        search: { title: I18n.tr("Buscar"), icon: "search" },
        tasks: { title: I18n.tr("Ventanas y apps fijadas"), icon: "select_window" },
        tray: { title: I18n.tr("Bandeja"), icon: "expand_less" },
        clipboard: { title: I18n.tr("Portapapeles"), icon: "content_paste" },
        keyboard: { title: I18n.tr("Idioma del teclado"), icon: "keyboard" },
        battery: { title: I18n.tr("Baterías"), icon: "battery_android_frame_full" },
        status: { title: I18n.tr("Red y volumen"), icon: "tune" },
        clock: { title: I18n.tr("Reloj"), icon: "schedule" }
    })
    readonly property var sections: [
        { key: "start", title: I18n.tr("Inicio") },
        { key: "center", title: I18n.tr("Centro") },
        { key: "end", title: I18n.tr("Final") },
        { key: "drawer", title: I18n.tr("Dentro de la bandeja") }
    ]
    readonly property var hidden: Object.keys(info).filter(id => !sections.some(s => list(s.key).includes(id)))

    function list(key: string): var {
        return Array.from(key === "drawer" ? Config.tray.modules : Config.bar[key]);
    }
    function store(key: string, modules: var): void {
        if (key === "drawer")
            Config.tray.modules = modules;
        else
            Config.bar[key] = modules;
    }
    function fits(id: string, key: string): bool {
        return key !== "drawer" || Config.drawerModules.includes(id);
    }
    // Sin `index`, queda al final.
    function place(id: string, key: string, index = -1): void {
        const from = key ? list(key).indexOf(id) : -1;
        if (from >= 0) {
            // La lista todavía cuenta el que se mueve.
            const l = list(key);
            l.splice(from, 1);
            l.splice(index < 0 ? l.length : index > from ? index - 1 : index, 0, id);
            if (l.join() !== list(key).join())
                store(key, l);
            return;
        }
        for (const s of sections) {
            if (list(s.key).includes(id))
                store(s.key, list(s.key).filter(m => m !== id));
        }
        if (key) {
            const l = list(key);
            l.splice(index < 0 ? l.length : index, 0, id);
            store(key, l);
        }
    }
    function move(key: string, index: int, delta: int): void {
        const l = list(key);
        const [id] = l.splice(index, 1);
        l.splice(index + delta, 0, id);
        store(key, l);
    }

    width: parent ? parent.width : 0
    spacing: 20

    ModuleDrag {
        id: drag
        sections: () => root.sections.map((s, i) => ({ key: s.key, group: groups.itemAt(i), rows: groups.itemAt(i)?.view ?? null, accepts: id => root.fits(id, s.key) })).concat([{ key: "", group: hiddenGroup, rows: null }])
        onDropped: (module, key, index) => root.place(module, key, index)
    }

    component ModuleRow: OrderRow {
        id: row
        property string module: ""
        property string section: ""
        icon: root.info[module]?.icon ?? "extension"
        title: root.info[module]?.title ?? module
        draggable: true
        onGrabbed: at => drag.start(row, module, at)
        onDragged: at => drag.move(at)
        onReleased: drag.drop()
        onCanceled: drag.cancel()
        Choice {
            options: [{ value: "start", text: I18n.tr("Inicio") }, { value: "center", text: I18n.tr("Centro") }, { value: "end", text: I18n.tr("Final") }].concat(root.fits(row.module, "drawer") ? [{ value: "drawer", text: I18n.tr("Bandeja") }] : [], [{ value: "", icon: "visibility_off" }])
            current: row.section
            onPicked: v => root.place(row.module, v)
        }
    }

    Label {
        width: parent.width
        text: I18n.tr("Arrastrá los módulos para ordenarlos o pasarlos a otra parte de la barra. También podés usar los botones.")
        color: Theme.textMuted
        wrapMode: Text.Wrap
    }
    Repeater {
        id: groups
        model: root.sections
        Group {
            id: group
            required property var modelData
            readonly property var items: root.list(modelData.key)
            readonly property alias view: rows
            title: modelData.title
            Label {
                visible: group.items.length === 0
                x: 16
                height: visible ? 44 : 0
                verticalAlignment: Text.AlignVCenter
                text: I18n.tr("Vacío")
                color: Theme.textMuted
            }
            Label {
                visible: group.modelData.key === "drawer" && group.items.length > 0 && root.hidden.includes("tray")
                x: 16
                width: parent.width - 32
                topPadding: 10
                bottomPadding: 6
                text: I18n.tr("La bandeja está oculta: estos módulos no se ven")
                color: Theme.attention
                wrapMode: Text.Wrap
            }
            Repeater {
                id: rows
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
        title: I18n.tr("Baterías")
        // En la bandeja va siempre como un ícono.
        visible: ["start", "center", "end"].some(key => root.list(key).includes("battery"))
        Option {
            title: I18n.tr("Vista en la barra")
            note: I18n.tr("La extendida muestra cada dispositivo con su nivel y ocupa más lugar")
            Choice {
                options: [{ value: "icon", text: I18n.tr("Simple") }, { value: "levels", text: I18n.tr("Extendida") }]
                current: Config.battery.view
                onPicked: v => Config.battery.view = v
            }
        }
    }
    Group {
        id: hiddenGroup
        title: I18n.tr("Ocultos")
        visible: root.hidden.length > 0
        Repeater {
            model: root.hidden
            ModuleRow { required property string modelData; module: modelData; movable: false }
        }
    }
}

import QtQuick
import qs.components
import qs.config

Column {
    id: root

    readonly property var info: ({
        wifi: { title: "Wi-Fi", icon: "wifi" },
        bluetooth: { title: "Bluetooth", icon: "bluetooth" },
        airplane: { title: I18n.tr("Modo avión"), icon: "flight" },
        nightlight: { title: I18n.tr("Luz nocturna"), icon: "nightlight" },
        dnd: { title: I18n.tr("No molestar"), icon: "notifications_off" },
        power: { title: I18n.tr("Perfil de energía"), icon: "bolt" }
    })
    readonly property var on: Array.from(Config.quick.tiles).filter(id => id in info)
    readonly property var off: Object.keys(info).filter(id => !on.includes(id))

    width: parent ? parent.width : 0
    spacing: 20

    Group {
        title: I18n.tr("Botones")
        Repeater {
            model: root.on.concat(root.off)
            OrderRow {
                required property string modelData
                required property int index
                readonly property bool shown: index < root.on.length
                icon: root.info[modelData].icon
                title: root.info[modelData].title
                movable: shown
                canUp: index > 0
                canDown: index < root.on.length - 1
                onMoved: delta => {
                    const l = Array.from(root.on);
                    const [id] = l.splice(index, 1);
                    l.splice(index + delta, 0, id);
                    Config.quick.tiles = l;
                }
                Toggle {
                    checked: parent.parent.shown
                    onToggled: Config.quick.tiles = checked ? root.on.filter(id => id !== modelData) : root.on.concat([modelData])
                }
            }
        }
    }
    Group {
        title: I18n.tr("Contenido del panel")
        SwitchOption { title: I18n.tr("Brillo de los monitores"); checked: Config.quick.brightness; onToggled: v => Config.quick.brightness = v }
        SwitchOption { title: I18n.tr("Multimedia"); note: I18n.tr("Lo que está sonando, con sus controles"); checked: Config.quick.media; onToggled: v => Config.quick.media = v }
    }
}

import QtQuick
import qs.components
import qs.config
import qs.platform.kde

Column {
    id: root

    readonly property var output: Displays.output
    readonly property bool on: output !== null && output.enabled

    width: parent ? parent.width : 0
    spacing: 20
    Component.onCompleted: Displays.reload()

    DisplayMap {}

    Row {
        visible: Displays.draft.length > 1
        spacing: 8
        Repeater {
            model: Displays.draft.map(o => o.name)
            ActionButton {
                required property string modelData
                filled: false
                highlighted: Displays.selected === modelData
                text: Displays.label(modelData)
                onClicked: Displays.selected = modelData
            }
        }
    }

    Group {
        visible: root.output !== null
        enabled: !Displays.confirming && !Displays.busy
        title: root.output ? Displays.label(root.output.name) : ""

        SwitchOption {
            visible: Displays.draft.length > 1
            title: "Usar esta pantalla"
            note: root.output?.mirror ? "Ahora duplica a otra pantalla; se cambia desde Más opciones" : ""
            checked: root.on
            onToggled: v => Displays.setEnabled(root.output.name, v)
        }
        SwitchOption {
            visible: root.on && Displays.draft.length > 1
            title: "Pantalla principal"
            note: checked ? "Para cambiarla, elegí otra pantalla como principal" : ""
            checked: root.output?.priority === 1
            onToggled: v => { if (v) Displays.setPrimary(root.output.name); }
        }
        SelectOption {
            visible: root.on
            title: "Resolución"
            options: root.output ? Displays.resolutions(root.output) : []
            current: root.output ? Displays.modeOf(root.output).width + "x" + Displays.modeOf(root.output).height : ""
            onPicked: v => {
                const [width, height] = v.split("x").map(Number);
                Displays.setResolution(root.output.name, width, height);
            }
        }
        SelectOption {
            visible: root.on
            title: "Frecuencia de actualización"
            options: root.output ? Displays.rates(root.output) : []
            current: root.output ? Displays.modeOf(root.output).id : ""
            onPicked: v => Displays.edit(root.output.name, { mode: v })
        }
        NumberOption {
            visible: root.on
            title: "Escala"
            note: "Tamaño del texto y de las ventanas"
            from: 50
            to: 300
            step: 5
            unit: " %"
            value: Math.round((root.output?.scale ?? 1) * 100)
            onChanged: v => Displays.edit(root.output.name, { scale: v / 100 })
        }
        SelectOption {
            visible: root.on
            title: "Orientación"
            options: Displays.rotations
            current: root.output?.rotation
            onPicked: v => Displays.edit(root.output.name, { rotation: v })
        }
        SelectOption {
            visible: root.on && root.output.vrr !== undefined
            title: "Frecuencia variable"
            note: "FreeSync o G-Sync. En automática, solo con apps a pantalla completa"
            options: Displays.vrrPolicies
            current: root.output?.vrr
            onPicked: v => Displays.edit(root.output.name, { vrr: v })
        }
        SwitchOption {
            visible: root.on && root.output.hdr !== undefined
            title: "HDR"
            note: "Activa también la gama de colores amplia"
            checked: root.output?.hdr === true
            onToggled: v => Displays.edit(root.output.name, root.output.wcg === undefined ? { hdr: v } : { hdr: v, wcg: v })
        }
    }

    ActionButton { text: "Más opciones de pantalla"; onClicked: Desktop.openSettings("kcm_kscreen") }
}

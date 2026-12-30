import QtQuick
import qs.components
import qs.config
import qs.platform.kde

// Una opción que definió el autor del fondo, con el control que le toca a su tipo.
Loader {
    id: root

    property var info: null

    width: parent ? parent.width : 0
    visible: item !== null
    sourceComponent: ({ bool: toggle, slider: number, color, combo, group })[info?.type] ?? null

    Component {
        id: group
        Label {
            leftPadding: 16
            topPadding: 14
            bottomPadding: 4
            text: root.info?.text ?? ""
            color: Theme.textMuted
            font.weight: Font.DemiBold
        }
    }
    Component {
        id: toggle
        SwitchOption {
            title: root.info?.text ?? ""
            checked: root.info?.value === true
            onToggled: v => Live.setProperty(root.info.key, v)
        }
    }
    Component {
        id: number
        LiveNumber {
            title: root.info?.text ?? ""
            from: root.info?.from ?? 0
            to: root.info?.to ?? 100
            step: root.info?.step ?? 1
            saved: root.info?.value ?? 0
            onPicked: v => Live.setProperty(root.info.key, Math.max(from, Math.min(to, v)))
        }
    }
    Component {
        id: color
        LiveColor {
            title: root.info?.text ?? ""
            value: root.info?.value ?? "#ffffff"
            onPicked: v => Live.setProperty(root.info.key, v)
        }
    }
    Component {
        id: combo
        SelectOption {
            title: root.info?.text ?? ""
            options: root.info?.options ?? []
            current: root.info?.value
            onPicked: v => Live.setProperty(root.info.key, v)
        }
    }
}

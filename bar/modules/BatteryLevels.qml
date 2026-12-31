import QtQuick
import qs.components
import qs.config
import qs.services

// Ícono y nivel de cada dispositivo, uno al lado del otro. De unos auriculares, el más bajo.
Grid {
    id: root

    required property bool vertical

    // Con columnas de más, Grid suma una separación al final.
    rows: vertical ? -1 : 1
    columns: vertical ? 1 : -1
    spacing: vertical ? 8 : 12
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter

    Repeater {
        model: Batteries.groups
        Grid {
            id: entry
            required property var modelData
            readonly property var device: modelData.device
            readonly property color ink: Batteries.low(device) ? Theme.attention : Theme.text
            rows: root.vertical ? -1 : 1
            columns: root.vertical ? 1 : -1
            spacing: root.vertical ? 0 : 4
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter

            Symbol { text: entry.modelData.icon; font.pixelSize: BarMetrics.glyph; color: entry.ink }
            Label { text: !Batteries.known(entry.device) ? "—" : Batteries.percent(entry.device) + (root.vertical ? "" : "%"); font.pixelSize: BarMetrics.text; color: entry.ink }
            Symbol { visible: Batteries.charging(entry.device); text: "bolt"; font.pixelSize: BarMetrics.text + 2; color: Theme.accent }
        }
    }
}

import QtQuick
import qs.components
import qs.config
import qs.platform.kde

// Plano de los monitores: se arrastran para ubicarlos.
Rectangle {
    id: root

    readonly property var shown: Displays.placed(Displays.draft)
    readonly property real spanX: Math.max(1, ...shown.map(o => o.x + Displays.sizeOf(o).width))
    readonly property real spanY: Math.max(1, ...shown.map(o => o.y + Displays.sizeOf(o).height))
    // Deja lugar alrededor para mover un monitor a cualquier lado.
    readonly property real ratio: Math.min((width - 40) / (spanX * 1.25), (height - 40) / (spanY * 1.25), 0.14)
    readonly property real originX: (width - spanX * ratio) / 2
    readonly property real originY: (height - spanY * ratio) / 2

    width: parent ? parent.width : 0
    height: 260
    radius: Theme.radius
    color: Theme.surface
    border.width: Theme.borderWidth
    border.color: Theme.border
    clip: true

    Repeater {
        model: root.shown.map(o => o.name)

        Rectangle {
            id: monitor
            required property string modelData
            readonly property var info: Displays.draft.find(o => o.name === modelData)
            readonly property size extent: info ? Displays.sizeOf(info) : Qt.size(1, 1)
            readonly property bool chosen: Displays.selected === modelData

            function reset(): void {
                x = Qt.binding(() => root.originX + (info?.x ?? 0) * root.ratio);
                y = Qt.binding(() => root.originY + (info?.y ?? 0) * root.ratio);
            }
            Component.onCompleted: reset()

            z: mouse.pressed ? 2 : chosen ? 1 : 0
            width: extent.width * root.ratio - 2
            height: extent.height * root.ratio - 2
            radius: Theme.radiusSmall
            color: mouse.containsMouse ? Theme.surfaceHover : Theme.popup
            border.width: chosen ? 2 : 1
            border.color: chosen ? Theme.accent : Theme.textMuted

            Column {
                anchors.centerIn: parent
                width: parent.width - 12
                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: monitor.modelData; font.weight: Font.DemiBold }
                Label {
                    readonly property var mode: monitor.info ? Displays.modeOf(monitor.info) : null
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: Theme.textMuted
                    text: mode ? mode.width + " × " + mode.height : ""
                }
                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; visible: monitor.info?.priority === 1; text: I18n.tr("Principal"); color: Theme.accent }
            }
            MouseArea {
                id: mouse
                property bool moved: false
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                enabled: !Displays.confirming && !Displays.busy
                drag.target: root.shown.length > 1 ? monitor : null
                drag.threshold: 4
                drag.onActiveChanged: if (drag.active) moved = true
                onPressed: {
                    moved = false;
                    Displays.selected = monitor.modelData;
                }
                onCanceled: monitor.reset()
                onReleased: {
                    if (moved)
                        Displays.move(monitor.modelData, Math.round((monitor.x - root.originX) / root.ratio), Math.round((monitor.y - root.originY) / root.ratio));
                    monitor.reset();
                }
            }
        }
    }
}

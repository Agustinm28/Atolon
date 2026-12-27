import QtQuick
import QtQml.Models
import qs.components
import qs.config
import qs.platform.kde

// Miniaturas de las ventanas de una app, para elegir cuál ver o cerrar.
BarPopup {
    id: root

    required property var source
    required property int row
    required property var entry

    readonly property bool group: entry.IsGroupParent === true
    readonly property int card: 216
    readonly property int gap: 6
    readonly property int count: group ? Math.max(1, windows.count) : 1
    readonly property int fit: Math.max(1, Math.floor(((bar.vertical ? bar.screen.height - 24 : bar.screen.width) - 24) / ((bar.vertical ? 154 : card) + gap)))
    readonly property int columns: bar.vertical ? Math.ceil(count / fit) : Math.min(count, fit)

    signal done

    // El tamaño queda fijo aunque se cierren ventanas mientras está abierto.
    Component.onCompleted: {
        const rows = Math.ceil(count / columns);
        canvas = Qt.size(columns * (card + gap) - gap + Theme.padding * 2, rows * (154 + gap) - gap + Theme.padding * 2);
        open = true;
    }

    component Card: Pressable {
        id: tile

        property int child: -1
        property var info
        readonly property string uuid: info.WinIdList?.[0] ?? ""

        width: root.card
        height: 154
        highlighted: info.IsActive === true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: event => {
            if (event.button === Qt.MiddleButton) {
                root.source.close(root.row, child);
                return;
            }
            root.source.activate(root.row, child);
            root.done();
        }

        AppIcon { x: 8; y: 8; width: 16; height: 16; source: tile.info.decoration }
        Label {
            x: 30
            width: close.x - x - 4
            height: 32
            verticalAlignment: Text.AlignVCenter
            text: tile.info.display ?? ""
        }
        Pressable {
            id: close
            x: parent.width - width - 4
            y: 4
            width: 24
            height: 24
            opacity: tile.hovered || hovered ? 1 : 0
            onClicked: root.source.close(root.row, tile.child)
            Symbol { anchors.centerIn: parent; text: "close"; font.pixelSize: 16 }
        }
        Rectangle {
            x: 8
            y: 34
            width: parent.width - 16
            height: parent.height - y - 8
            radius: 4
            color: Theme.surface

            // Una ventana minimizada no se dibuja: se ve su ícono.
            AppIcon {
                anchors.centerIn: parent
                visible: !(shot.item?.ready ?? false)
                width: 40
                height: 40
                source: tile.info.decoration
                opacity: 0.8
            }
            Loader {
                id: shot
                anchors.fill: parent
                active: tile.uuid !== "" && tile.info.IsMinimized !== true
                sourceComponent: Thumbnail { uuid: tile.uuid }
            }
        }
    }

    Grid {
        columns: root.columns
        spacing: root.gap

        Repeater {
            model: root.group ? null : 1
            Card { info: root.entry }
        }
        Repeater {
            model: DelegateModel {
                id: windows
                model: root.group ? root.source : null
                rootIndex: root.source.makeModelIndex(root.row)
                delegate: Card {
                    required property int index
                    required property var model
                    child: index
                    info: model
                }
            }
        }
    }
}

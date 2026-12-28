import QtQuick
import qs.components
import qs.config
import qs.services

// Fijados, últimas instaladas y, debajo, todas las apps agrupadas por letra. Es una única lista
// para que solo se creen las filas visibles.
ListView {
    id: root

    required property int columns
    required property real cellWidth
    readonly property bool grid: Config.menu.view !== "list"

    signal openFolder(int index, Item item)
    signal launch(var entry)
    signal menuRequested(var entry, Item item, real x, real y)

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: Apps.rows(grid ? columns : 1)

    // Si cambia el alto de los fijados, la lista se queda arriba salvo que el
    // usuario ya se haya desplazado.
    property bool scrolled: false
    onMovementEnded: scrolled = !atYBeginning

    Scroller { view: root; inset: -14; onScrolled: root.scrolled = true }

    header: Column {
        width: root.width
        onHeightChanged: if (!root.scrolled) Qt.callLater(root.positionViewAtBeginning)
        bottomPadding: 4

        Label {
            visible: Pins.shown.length > 0
            text: I18n.tr("Fijadas")
            font.weight: Font.DemiBold
            font.pixelSize: Theme.fontSize + 1
            leftPadding: 10
            bottomPadding: 6
        }
        PinnedGrid {
            z: 1
            width: parent.width
            columns: root.columns
            cellWidth: root.cellWidth
            onOpenFolder: (index, item) => root.openFolder(index, item)
            onLaunch: entry => root.launch(entry)
            onMenuRequested: (entry, item, x, y) => root.menuRequested(entry, item, x, y)
        }
        Label {
            visible: recent.count > 0
            text: I18n.tr("Agregadas recientemente")
            font.weight: Font.DemiBold
            font.pixelSize: Theme.fontSize + 1
            leftPadding: 10
            topPadding: Pins.shown.length > 0 ? 12 : 0
            bottomPadding: 6
        }
        Grid {
            columns: root.columns
            Repeater {
                id: recent
                model: RecentApps.list.slice(0, root.columns * Math.max(0, Math.min(3, Config.menu.recentRows)))
                AppTile {
                    id: recentTile
                    required property var modelData
                    width: root.cellWidth
                    height: 92
                    entry: modelData
                    onClicked: event => {
                        if (event.button === Qt.RightButton)
                            root.menuRequested(entry, recentTile, event.x, event.y);
                        else
                            root.launch(entry);
                    }
                }
            }
        }
        Item {
            width: parent.width
            height: 44

            Label {
                anchors.verticalCenter: parent.verticalCenter
                x: 10
                text: I18n.tr("Todas")
                font.weight: Font.DemiBold
                font.pixelSize: Theme.fontSize + 1
            }
            Pressable {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                width: 32
                height: 32
                onClicked: Config.menu.view = root.grid ? "list" : "grid"
                Symbol { anchors.centerIn: parent; text: root.grid ? "view_list" : "grid_view" }
            }
        }
    }

    delegate: Item {
        id: line
        required property var modelData
        readonly property bool isHeader: modelData.letter !== ""
        width: root.width
        height: isHeader ? 30 : root.grid ? 92 : 40

        Label {
            anchors.verticalCenter: parent.verticalCenter
            x: 10
            visible: line.isHeader
            text: line.modelData.letter
            color: Theme.textMuted
            font.weight: Font.DemiBold
        }
        Row {
            Repeater {
                model: line.modelData.apps
                AppTile {
                    id: tile
                    required property var modelData
                    row: !root.grid
                    width: root.grid ? root.cellWidth : root.width
                    height: line.height
                    entry: modelData
                    onClicked: event => {
                        if (event.button === Qt.RightButton)
                            root.menuRequested(entry, tile, event.x, event.y);
                        else
                            root.launch(entry);
                    }
                }
            }
        }
    }
}

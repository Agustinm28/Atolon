import QtQuick
import qs.components
import qs.config
import qs.services

ListView {
    id: root

    required property string query

    signal launch(var entry)
    signal searchEverywhere
    signal menuRequested(var entry, Item item, real x, real y)

    function accept(): void {
        if (currentIndex >= 0 && currentIndex < count)
            pick(model[currentIndex]);
    }
    function pick(item: var): void {
        if (item.entry)
            launch(item.entry);
        else
            searchEverywhere();
    }

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    highlightMoveDuration: 0
    // La última fila delega en KRunner: archivos, cálculos, ajustes, etc.
    model: Apps.search(query, 30).map(entry => ({ entry })).concat([{ entry: null }])
    onModelChanged: currentIndex = 0

    // El contenedor es un Loader del mismo tamaño.
    Scroller { view: root; inset: -14 }

    delegate: AppTile {
        id: tile
        required property var modelData
        required property int index
        width: root.width
        height: 44
        row: true
        selected: ListView.isCurrentItem
        entry: modelData.entry
        title: entry ? entry.name : I18n.tr("Buscar «%1» en todo el sistema").arg(root.query)
        onClicked: event => {
            if (event.button === Qt.RightButton) {
                if (entry)
                    root.menuRequested(entry, tile, event.x, event.y);
            } else {
                root.pick(modelData);
            }
        }

        Symbol {
            visible: tile.entry === null
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            text: "travel_explore"
        }
    }
}

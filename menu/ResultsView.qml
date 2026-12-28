import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Resultados: cuentas, apps, páginas de configuración y archivos.
ListView {
    id: root

    required property string query

    signal launch(var entry)
    signal searchEverywhere
    signal close
    signal menuRequested(var entry, Item item, real x, real y)

    readonly property var apps: Apps.search(query, 30)
    readonly property var pages: {
        const words = Apps.normalize(query).split(/\s+/);
        const starts = text => words.every(w => Apps.normalize(text).split(/\s+/).some(t => t.startsWith(w)));
        return words[0].length < 2 ? [] : SettingsPages.list.filter(p => starts(p.title + " " + p.words)).slice(0, 3);
    }
    property var files: []
    // Las primeras apps van arriba; las demás, después de lo que también coincide.
    readonly property int leading: 5
    readonly property var rows: {
        const app = entry => ({ entry, title: entry.name, icon: entry.icon });
        const out = [];
        if (runners.answer)
            out.push({ title: runners.answer, symbol: "calculate", note: I18n.tr("Enter copia el resultado"), run: () => Quickshell.clipboardText = runners.number });
        out.push(...apps.slice(0, leading).map(app));
        out.push(...pages.map(p => ({ title: p.title, symbol: p.icon, note: I18n.tr("Configuración de Atolon"), run: () => Desktop.openAtolonSettings(p.id) })));
        out.push(...runners.settings.slice(0, 3).map(s => ({ title: s.text, icon: s.icon, note: I18n.tr("Configuración del sistema"), run: () => Desktop.openSettings(s.id.replace("krunner_systemsettings_", "")) })));
        out.push(...files.map(f => ({ title: f.name, icon: f.icon, note: f.place, run: () => Desktop.openFile(f.path) })));
        out.push(...apps.slice(leading).map(app));
        // La última fila delega en KRunner.
        out.push({ title: I18n.tr("Buscar «%1» en todo el sistema").arg(query), symbol: "travel_explore", everywhere: true });
        return out;
    }

    function accept(): void {
        if (currentIndex >= 0 && currentIndex < count)
            pick(model[currentIndex]);
    }
    function pick(item: var): void {
        if (item.entry) {
            launch(item.entry);
        } else if (item.everywhere) {
            searchEverywhere();
        } else {
            item.run();
            close();
        }
    }

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    highlightMoveDuration: 0
    // Los archivos y ajustes llegan después: no tienen que mover lo elegido.
    property int chosen: 0
    onRowsChanged: {
        const at = chosen;
        model = rows;
        currentIndex = Math.min(at, rows.length - 1);
    }
    onCurrentIndexChanged: if (model === rows && currentIndex >= 0) chosen = currentIndex
    onQueryChanged: {
        chosen = 0;
        currentIndex = 0;
        if (query.length < 2)
            files = [];
        wait.restart();
    }
    Component.onCompleted: wait.restart()

    // El contenedor es un Loader del mismo tamaño.
    Scroller { view: root; inset: -14 }

    SearchRunners { id: runners; query: root.query }
    Timer {
        id: wait
        interval: 120
        onTriggered: {
            if (root.query.length < 2)
                return;
            if (finder.running)
                return restart();
            finder.command = ["python3", Quickshell.shellPath("services/files.py"), root.query];
            finder.asked = root.query;
            finder.running = true;
        }
    }
    Process {
        id: finder
        property string asked: ""
        stdout: StdioCollector {
            onStreamFinished: {
                if (finder.asked !== root.query)
                    return;
                try {
                    root.files = JSON.parse(text);
                } catch (e) {
                    root.files = [];
                }
            }
        }
    }

    delegate: AppTile {
        id: tile
        required property var modelData
        required property int index
        width: root.width
        height: 44
        row: true
        selected: ListView.isCurrentItem
        entry: modelData.symbol ? null : modelData
        title: modelData.title
        trailing: note.visible ? note.width + 12 : 0
        onClicked: event => {
            if (event.button === Qt.RightButton) {
                if (modelData.entry)
                    root.menuRequested(modelData.entry, tile, event.x, event.y);
            } else {
                root.pick(modelData);
            }
        }

        Symbol {
            visible: tile.entry === null
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            text: tile.modelData.symbol ?? ""
            color: tile.modelData.everywhere ? Theme.text : Theme.accent
        }
        Label {
            id: note
            visible: text !== ""
            anchors.verticalCenter: parent.verticalCenter
            x: parent.width - width - 14
            width: Math.min(implicitWidth, parent.width * 0.45)
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideMiddle
            color: Theme.textMuted
            text: tile.modelData.note ?? ""
        }
    }
}

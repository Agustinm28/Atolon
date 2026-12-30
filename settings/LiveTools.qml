import QtQuick
import qs.components
import qs.config
import qs.platform.kde

// Buscar, ordenar y volver a leer los fondos animados.
Item {
    id: root

    readonly property var all: Live.info?.wallpapers ?? []
    readonly property var words: I18n.plain(search.text).split(/\s+/).filter(w => w)
    readonly property bool searching: words.length > 0
    // Los que coinciden, en el orden elegido. Llegan ordenados por nombre.
    readonly property var found: {
        const list = all.filter(p => {
            const text = I18n.plain([p.title, p.type, ...(p.tags ?? [])].join(" "));
            return words.every(w => text.includes(w));
        });
        const by = ({ added: (a, b) => b.added - a.added, size: (a, b) => b.size - a.size, type: (a, b) => a.type.localeCompare(b.type) })[Config.live.sort];
        return by ? list.sort(by) : list;
    }

    width: parent ? parent.width : 0
    height: 46

    SearchField {
        id: search
        visible: root.all.length > 0
        x: 16
        y: 12
        width: sort.x - x - 8
        placeholder: I18n.tr("Buscar un fondo")
    }
    DropMenu {
        id: sort
        visible: root.all.length > 0
        x: refresh.x - width - 8
        y: 12
        options: [
            { value: "name", text: I18n.tr("Por nombre") },
            { value: "added", text: I18n.tr("Más nuevos") },
            { value: "size", text: I18n.tr("Más pesados") },
            { value: "type", text: I18n.tr("Por tipo") }
        ]
        current: Config.live.sort
        onPicked: v => Config.live.sort = v
    }
    Pressable {
        id: refresh
        x: root.width - width - 16
        y: 12
        width: 34
        height: 34
        filled: true
        onClicked: {
            Live.load();
            turn.restart();
        }
        Symbol {
            id: arrows
            anchors.centerIn: parent
            text: "refresh"
            font.pixelSize: 18
        }
        // Una vuelta, aunque la lectura sea instantánea: así se ve que respondió.
        RotationAnimation {
            id: turn
            target: arrows
            from: 0
            to: 360
            duration: 600
            easing.type: Easing.InOutQuad
            onFinished: if (Live.loading) restart()
        }
    }
}

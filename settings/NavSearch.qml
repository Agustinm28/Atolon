import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// Buscador de la configuración: páginas y opciones puntuales. Las opciones salen de
// search.json, que arma packaging/search.py a partir de las mismas páginas.
FocusScope {
    id: root

    required property var pages
    readonly property bool searching: words.length > 0
    readonly property var words: I18n.plain(input.text).split(/\s+/).filter(w => w)
    property int at: 0

    // { index, title, group, tab }; una página no tiene grupo.
    signal picked(var hit)

    function clear(): void {
        input.text = "";
    }
    function pick(hit: var): void {
        if (hit)
            picked(hit);
    }

    readonly property var entries: {
        if (!searching)
            return [];
        const list = pages.map((p, index) => ({ index, title: p.title, group: "", tab: "", page: true, extra: p.words ?? "" }));
        for (const e of JSON.parse(file.text() || "[]")) {
            const index = pages.findIndex(p => p.id === e.page);
            if (index >= 0)
                list.push({ index, title: I18n.tr(e.title), group: e.group ? I18n.tr(e.group) : "", tab: e.tab ?? "", page: false, extra: e.notes.map(n => I18n.tr(n)).join(" ") });
        }
        for (const e of list) {
            e.name = I18n.plain(e.title);
            e.about = I18n.plain(e.extra);
            e.place = I18n.plain(pages[e.index].title + " " + e.group);
        }
        return list;
    }
    readonly property var found: {
        const starts = (text, word) => text.split(/[\s(/+-]+/).some(t => t.startsWith(word));
        // «wifi» encuentra Wi-Fi, y «batería» también Baterías o battery, Batteries.
        const near = (text, word) => text.replace(/-/g, "").includes(word) || (word.length > 5 && starts(text, word.slice(0, -1)));
        const hits = [];
        for (const e of entries) {
            // Dónde está solo afina: «sonido» no trae todo lo de esa página.
            let own = false;
            let score = e.page ? 15 : e.tab ? -15 : 0;
            const all = words.every(w => {
                const value = e.name.startsWith(w) ? 100 : starts(e.name, w) ? 80 : w.length > 2 && (e.name.includes(w) || near(e.name, w)) ? 50
                    : starts(e.about, w) ? 30 : 0;
                own = own || value > 0;
                score += value || 10;
                return value > 0 || (!e.page && starts(e.place, w));
            });
            if (all && own)
                hits.push({ e, score });
        }
        return hits.sort((a, b) => b.score - a.score || a.e.index - b.e.index).slice(0, 30).map(h => h.e);
    }
    onFoundChanged: {
        at = 0;
        list.positionViewAtBeginning();
    }

    FileView {
        id: file
        path: Quickshell.shellPath("settings/search.json")
        preload: false
        blockAllReads: true
    }
    Shortcut {
        sequences: [StandardKey.Find]
        onActivated: {
            input.forceActiveFocus();
            input.selectAll();
        }
    }

    Rectangle {
        id: box
        width: parent.width
        height: 38
        radius: Theme.radiusSmall
        color: Theme.surface
        border.width: 1
        border.color: input.activeFocus ? Theme.accent : Theme.border

        // Todo el campo, menos la cruz, se usa para escribir.
        MouseArea {
            width: input.x + input.width
            height: parent.height
            cursorShape: Qt.IBeamCursor
            onPressed: input.forceActiveFocus()
        }
        Symbol { x: 11; anchors.verticalCenter: parent.verticalCenter; text: "search"; font.pixelSize: 18; color: Theme.textMuted }
        Label { x: input.x; width: input.width; anchors.verticalCenter: parent.verticalCenter; visible: input.text === ""; text: I18n.tr("Buscar en la configuración"); color: Theme.textMuted }
        TextInput {
            id: input
            x: 38
            width: parent.width - x - (erase.visible ? 36 : 10)
            height: parent.height
            focus: true
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            selectByMouse: true
            color: Theme.text
            selectionColor: Theme.accent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            HoverHandler { cursorShape: Qt.IBeamCursor }
            Keys.priority: Keys.BeforeItem
            Keys.onPressed: event => {
                const step = { [Qt.Key_Down]: 1, [Qt.Key_Up]: -1, [Qt.Key_PageDown]: 7, [Qt.Key_PageUp]: -7 }[event.key];
                if (step && root.searching) {
                    root.at = Math.max(0, Math.min(root.found.length - 1, root.at + step));
                    list.positionViewAtIndex(root.at, ListView.Contain);
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.pick(root.found[root.at]);
                } else if (event.key === Qt.Key_Escape && text) {
                    root.clear();
                } else {
                    return;
                }
                event.accepted = true;
            }
        }
        Pressable {
            id: erase
            visible: input.text !== ""
            x: parent.width - width - 5
            anchors.verticalCenter: parent.verticalCenter
            width: 28
            height: 28
            onClicked: {
                root.clear();
                input.forceActiveFocus();
            }
            Symbol { anchors.centerIn: parent; text: "close"; font.pixelSize: 16; color: Theme.textMuted }
        }
    }

    Label {
        visible: root.searching && root.found.length === 0
        x: 12
        y: box.height + 16
        text: I18n.tr("Sin resultados")
        color: Theme.textMuted
    }
    ListView {
        id: list
        visible: root.searching
        y: box.height + 10
        width: parent.width
        height: parent.height - y
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: root.found
        Scroller { view: list; inset: -11 }

        delegate: Pressable {
            id: row
            required property var modelData
            required property int index
            readonly property string place: modelData.page ? "" : root.pages[modelData.index].title + (modelData.group ? " · " + modelData.group : "")
            width: ListView.view.width
            height: Math.max(40, texts.height + 14)
            highlighted: index === root.at
            onClicked: {
                root.at = index;
                root.pick(modelData);
            }

            Symbol { x: 12; anchors.verticalCenter: parent.verticalCenter; text: root.pages[row.modelData.index].icon; color: row.highlighted ? Theme.accent : Theme.text }
            Column {
                id: texts
                x: 46
                width: parent.width - 54
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Label { width: parent.width; text: row.modelData.title; font.pixelSize: Theme.fontSize + 1; wrapMode: Text.Wrap; maximumLineCount: 2 }
                Label { width: parent.width; visible: text !== ""; text: row.place; color: Theme.textMuted; font.pixelSize: Theme.fontSize - 1 }
            }
        }
    }
}

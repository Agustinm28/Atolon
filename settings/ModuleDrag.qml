import QtQuick
import qs.components
import qs.config

// Arrastre de los módulos entre las secciones de la barra. Dibuja, por encima de
// la ventana, el que se lleva y el lugar donde va a quedar.
Item {
    id: root

    // Lista desplazable donde está la página: avanza sola al llegar a un borde.
    property Flickable view: null
    // Devuelve [{ key, group, rows }], con las filas de cada sección; sin `rows`, el orden
    // da igual; `accepts(módulo)` dice cuáles entran. Es una función porque las secciones se crean después.
    required property var sections
    property var places: []
    property string module: ""
    property string icon: ""
    property string title: ""
    readonly property bool active: module !== ""
    // Dónde quedaría: { key, index }, o null fuera de la página.
    property var target: null
    // La ventana de la fila: sin `parent`, este elemento no tiene una propia.
    property Item surface: null
    property point pointer
    property point grip
    property rect mark
    property bool line: false
    signal dropped(string module, string key, int index)

    function start(row: Item, id: string, at: point): void {
        for (let item = row.parent; item && !view; item = item.parent) {
            if (item instanceof Flickable)
                view = item;
        }
        surface = row.Window.contentItem;
        places = sections();
        ghost.height = row.height;
        icon = row.icon;
        title = row.title;
        grip = Qt.point(Math.min(at.x, ghost.width - 16), at.y);
        module = id;
    }
    function move(at: point): void {
        pointer = at;
        aim();
    }
    function cancel(): void {
        module = "";
        target = null;
    }
    function drop(): void {
        const id = module, to = target;
        cancel();
        // Al cambiar la lista se rehacen las filas, también la que se soltó.
        if (id && to)
            Qt.callLater(() => root.dropped(id, to.key, to.index));
    }
    function bounds(item: Item): rect {
        const at = item.mapToItem(root.parent, 0, 0);
        return Qt.rect(at.x, at.y, item.width, item.height);
    }
    function aim(): void {
        if (!active)
            return;
        const y = pointer.y - grip.y + ghost.height / 2;
        let best = null, least = Infinity;
        for (const place of places) {
            if (!place.group?.visible || !(place.accepts?.(module) ?? true))
                continue;
            const box = bounds(place.group.panel);
            const away = Math.max(box.y - y, y - box.y - box.height, 0);
            if (away < least) {
                least = away;
                best = { place, box };
            }
        }
        if (!best || pointer.x < best.box.x - 40 || pointer.x > best.box.x + best.box.width + 40) {
            target = null;
            return;
        }
        const { place, box } = best;
        const rows = [];
        for (let i = 0; i < (place.rows?.count ?? 0); i++)
            rows.push(bounds(place.rows.itemAt(i)));
        const index = rows.filter(r => r.y + r.height / 2 < y).length;
        line = rows.length > 0;
        mark = !line ? box : Qt.rect(box.x + 12, (index < rows.length ? rows[index].y : rows[index - 1].y + rows[index - 1].height) - 1, box.width - 24, 2);
        target = { key: place.key, index };
    }

    parent: active ? surface : null
    width: parent?.width ?? 0
    height: parent?.height ?? 0
    visible: active
    z: 100

    Connections {
        target: root.active ? root.view : null
        function onContentYChanged() { root.aim(); }
    }
    Timer {
        readonly property rect box: root.active && root.view ? root.bounds(root.view) : Qt.rect(0, 0, 0, 0)
        // Píxeles por paso, más rápido cuanto más cerca del borde.
        readonly property real pace: {
            const over = root.pointer.y - (box.y + box.height - 56), under = box.y + 56 - root.pointer.y;
            return over > 0 ? Math.min(14, over / 4) : under > 0 ? -Math.min(14, under / 4) : 0;
        }
        interval: 16
        repeat: true
        running: root.active && root.view !== null && pace !== 0
        onTriggered: root.view.contentY = Math.max(0, Math.min(Math.max(0, root.view.contentHeight - root.view.height), root.view.contentY + pace))
    }

    // Lo que queda fuera de la página al desplazarla no se dibuja.
    Item {
        readonly property rect box: root.active && root.view ? root.bounds(root.view) : Qt.rect(0, 0, 0, 0)
        x: box.x
        y: box.y
        width: box.width
        height: box.height
        clip: true
        Rectangle {
            visible: root.target !== null
            x: root.mark.x - parent.x
            y: root.mark.y - parent.y
            width: root.mark.width
            height: root.mark.height
            radius: root.line ? 1 : Theme.radius
            color: root.line ? Theme.accent : "transparent"
            border.width: root.line ? 0 : 2
            border.color: Theme.accent
        }
    }
    Rectangle {
        id: ghost
        // Angosto, para que se vea la línea que marca el lugar.
        width: name.implicitWidth + 74 + 20
        x: root.pointer.x - root.grip.x
        y: root.pointer.y - root.grip.y
        radius: Theme.radiusSmall
        color: Qt.rgba(Theme.popup.r, Theme.popup.g, Theme.popup.b, 1)
        border.width: 1
        border.color: root.target ? Theme.accent : Theme.border
        opacity: root.target ? 1 : 0.6
        Symbol { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "drag_indicator"; font.pixelSize: 18; color: Theme.textMuted }
        Symbol { x: 40; anchors.verticalCenter: parent.verticalCenter; text: root.icon }
        Label { id: name; x: 74; anchors.verticalCenter: parent.verticalCenter; text: root.title; font.pixelSize: Theme.fontSize + 1 }
    }
}

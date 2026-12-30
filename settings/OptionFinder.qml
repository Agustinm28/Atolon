import QtQuick
import qs.config
import qs.platform.kde

// Lleva la página hasta la opción que se eligió en el buscador y la marca un momento.
Item {
    id: root

    required property Item page
    // Menú de los fondos animados, si está abierto.
    property Item overlay: null
    property var hit: null
    property int tries: 0

    function go(target: var): void {
        stop();
        if (target.page)
            return;
        hit = target;
        tries = 0;
        seek.start();
    }
    function stop(): void {
        seek.stop();
        fade.stop();
        mark.parent = root;
        mark.opacity = 0;
        hit = null;
    }
    // La que está a la vista con ese título; si hay varias, la de ese grupo.
    function locate(from: Item, title: string, group: string): Item {
        const all = [];
        const walk = (item, inside) => {
            if (!item.visible)
                return;
            if (item !== from && item.title === title)
                all.push({ item, inside });
            const next = inside || (group !== "" && item.title === group);
            for (const child of item.children)
                walk(child, next);
        };
        walk(from, false);
        return (all.find(a => a.inside) ?? all[0])?.item ?? null;
    }
    function bring(item: Item): void {
        let view = item.parent;
        while (view && view.contentY === undefined)
            view = view.parent;
        if (!view)
            return;
        const y = item.mapToItem(view.contentItem, 0, 0).y;
        const space = Math.max(20, (view.height - item.height) / 3);
        view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, y - space));
    }

    Timer {
        id: seek
        interval: 60
        repeat: true
        onTriggered: {
            root.tries++;
            const hit = root.hit;
            // Los fondos animados se leen al abrir la página.
            if (hit.tab && !Live.info && root.tries < 50)
                return;
            const live = hit.tab !== "" && (Live.info?.active ?? false);
            if (live) {
                Live.menu = true;
                if (!root.overlay)
                    return;
                root.overlay.tab = hit.tab;
            }
            const from = live ? root.overlay : root.page;
            let item = root.locate(from, hit.title, hit.group);
            // Puede estar oculta porque depende de otra: se muestra su grupo.
            if (!item && (root.tries > 8 || hit.tab && !live)) {
                item = root.locate(from, live ? hit.group : hit.tab ? I18n.tr("Fondo de pantalla") : hit.group, "");
                if (!item)
                    return root.stop();
            }
            if (!item)
                return;
            const target = item.panel ?? item;
            root.bring(item);
            if (mark.parent !== target) {
                mark.parent = target;
                fade.restart();
            }
            // Un rato más, por si algo de la página termina de cargar y la corre.
            if (++root.settled > 6)
                seek.stop();
        }
        onRunningChanged: root.settled = 0
    }
    property int settled: 0

    Rectangle {
        id: mark
        opacity: 0
        visible: opacity > 0
        x: 4
        width: (parent?.width ?? 0) - 8
        height: parent?.height ?? 0
        radius: Theme.radiusSmall
        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
        border.width: 2
        border.color: Theme.accent
        SequentialAnimation {
            id: fade
            NumberAnimation { target: mark; property: "opacity"; to: 1; duration: Theme.animation }
            PauseAnimation { duration: 1400 }
            NumberAnimation { target: mark; property: "opacity"; to: 0; duration: 500 }
        }
    }
}

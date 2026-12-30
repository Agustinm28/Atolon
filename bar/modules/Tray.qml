import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.bar
import qs.components
import qs.config
import qs.services
import qs.tray

// Íconos elegidos a la vista y un drawer con el resto.
Grid {
    id: root

    required property var bar
    property real before: BarMetrics.gap / 2
    property real after: BarMetrics.gap / 2

    readonly property var items: SystemTray.items.values
    readonly property var shown: items.filter(i => isPinned(i) || i.status === Status.NeedsAttention)
    readonly property var hidden: items.filter(i => !shown.includes(i))

    // Módulos de la barra que se eligió guardar acá; uno que también está en la barra, no.
    readonly property var modules: {
        const placed = Array.from(Config.bar.start).concat(Array.from(Config.bar.center), Array.from(Config.bar.end));
        return Array.from(Config.tray.modules).filter((m, i, all) => Config.drawerModules.includes(m) && !placed.includes(m) && all.indexOf(m) === i);
    }
    readonly property int stored: hidden.length + modules.length
    // El panel del portapapeles se abre sobre el botón del drawer.
    readonly property bool holdsClipboard: modules.includes("clipboard")
    function claimClipboard(): void {
        if (holdsClipboard)
            bar.clipboardButton = chevron;
        else if (bar.clipboardButton === chevron)
            bar.clipboardButton = null;
    }
    onHoldsClipboardChanged: claimClipboard()
    Component.onCompleted: {
        bar.trayArea = root;
        claimClipboard();
    }
    Component.onDestruction: {
        if (bar && bar.trayArea === root)
            bar.trayArea = null;
        if (bar && bar.clipboardButton === chevron)
            bar.clipboardButton = null;
    }
    // Lo guarda en el drawer o lo saca a la barra, al lado de la bandeja.
    function moveModule(module: string, inside: bool): void {
        const stored = Array.from(Config.tray.modules).filter(m => m !== module);
        for (const key of ["start", "center", "end"]) {
            const list = Array.from(Config.bar[key]);
            const next = list.filter(m => m !== module);
            const at = next.indexOf("tray");
            if (!inside && at >= 0)
                next.splice(at + 1, 0, module);
            if (next.join() !== list.join())
                Config.bar[key] = next;
        }
        Config.tray.modules = inside ? stored.concat([module]) : stored;
    }
    function openModule(module: string): void {
        // KWin no deja abierto el drawer debajo de otro panel.
        drawer.open = false;
        if (module === "clipboard") {
            ShellState.toggleClipboard(bar.screen.name);
        } else {
            panel.module = module;
            panel.open = true;
        }
    }

    // Las apps de Electron comparten id, así que se distinguen por el título.
    function key(item: var): string {
        return item.id.startsWith("chrome_status_icon") ? item.id + "|" + (item.title || item.tooltipTitle) : item.id;
    }
    function isPinned(item: var): bool {
        return Array.from(Config.tray.visible).includes(key(item));
    }
    function togglePin(item: var): void {
        const k = key(item);
        const list = Array.from(Config.tray.visible);
        Config.tray.visible = list.includes(k) ? list.filter(i => i !== k) : list.concat([k]);
    }

    // Arrastre entre la barra y el drawer: el ícono o módulo, de dónde salió y el puntero en
    // coordenadas de la pantalla.
    property Item dragged: null
    property bool fromBar: false
    property point at: Qt.point(0, 0)
    readonly property rect goal: {
        const none = Qt.rect(0, 0, 0, 0);
        if (!dragged)
            return none;
        const inside = (r, slack) => at.x >= r.x - slack && at.x < r.x + r.width + slack && at.y >= r.y - slack && at.y < r.y + r.height + slack;
        if (!fromBar)
            return [0, 1, 2].some(i => inside(bar.hitArea(i), 4)) ? onScreen(root) : none;
        const button = onScreen(chevron);
        if (!drawer.visible)
            return inside(button, 0) ? button : none;
        const panel = Qt.rect(drawer.screenX(), drawer.screenY(), drawer.width, drawer.height);
        return inside(panel, 8) || inside(button, 0) ? panel : none;
    }
    function onScreen(part: Item): rect {
        const p = part.mapToItem(null, 0, 0);
        return Qt.rect(p.x + (bar.position === "right" ? bar.screen.width - bar.depth : 0),
            p.y + (bar.position === "bottom" ? bar.screen.height - bar.depth : 0), part.width, part.height);
    }
    function drag(icon: Item, visible: bool): void {
        fromBar = visible;
        dragged = icon;
        if (visible) {
            // Se abre sin tomar el foco, que cortaría el arrastre.
            ShellState.closeAll();
            drawer.loose = true;
            opener.start();
        }
        track(icon);
    }
    function track(icon: Item): void {
        if (dragged !== icon)
            return;
        const p = icon.mapToItem(null, icon.pointer.x, icon.pointer.y);
        const origin = fromBar ? onScreen(bar.contentItem) : Qt.rect(drawer.screenX(), drawer.screenY(), 0, 0);
        at = Qt.point(origin.x + p.x, origin.y + p.y);
    }
    function drop(icon: Item, accepted: bool): void {
        if (dragged !== icon)
            return;
        const item = icon.item;
        const module = icon.module ?? "";
        const done = accepted && goal.width > 0;
        dragged = null;
        opener.stop();
        // Al sacar el último, el drawer queda vacío.
        if (fromBar ? !(done && drawer.visible) : done && stored <= 1)
            drawer.open = false;
        if (done && module)
            moveModule(module, fromBar);
        else if (done)
            togglePin(item);
    }
    // Espera a que el botón del drawer tenga su lugar en la barra.
    Timer {
        id: opener
        interval: 40
        onTriggered: drawer.open = true
    }
    LazyLoader {
        active: root.dragged !== null
        TrayGhost {
            screen: root.bar.screen
            icon: root.dragged?.item?.icon ?? ""
            module: root.dragged?.module ?? ""
            at: root.at
            goal: root.goal
        }
    }

    // Con columnas de más, Grid suma una separación al final.
    rows: bar.vertical ? -1 : 1
    columns: bar.vertical ? 1 : -1
    spacing: BarMetrics.gap
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter

    BarButton {
        id: chevron
        bar: root.bar
        before: root.before
        after: root.shown.length > 0 ? BarMetrics.gap / 2 : root.after
        visible: root.stored > 0 || drawer.loose
        width: root.bar.vertical ? root.bar.cell : BarMetrics.slot
        height: root.bar.vertical ? BarMetrics.slot : root.bar.cell
        highlighted: drawer.open || panel.open || (root.holdsClipboard && root.bar.clipboardOpen)
        // El clic que cierra el panel de un módulo no abre el drawer.
        onClicked: if (!panel.open && Date.now() - panel.closedAt >= 250) drawer.toggle()

        Symbol {
            anchors.centerIn: parent
            font.pixelSize: BarMetrics.glyph
            // Una batería baja no se vería con el drawer cerrado.
            color: root.modules.includes("battery") && Batteries.anyLow ? Theme.attention : Theme.text
            text: ({ bottom: "keyboard_arrow_up", top: "keyboard_arrow_down", left: "keyboard_arrow_right", right: "keyboard_arrow_left" })[root.bar.position]
        }
    }

    Repeater {
        model: ScriptModel { values: root.shown }

        TrayIcon {
            id: icon
            required property var modelData
            required property int index
            item: modelData
            iconSize: BarMetrics.trayIcon
            reach: root.bar.reach(index === 0 && !chevron.visible ? root.before : BarMetrics.gap / 2, index === root.shown.length - 1 ? root.after : BarMetrics.gap / 2)
            width: root.bar.vertical ? root.bar.cell : BarMetrics.slot
            height: root.bar.vertical ? BarMetrics.slot : root.bar.cell
            // Los que solo piden atención no están fijados: vuelven solos al drawer.
            movable: root.isPinned(modelData)
            opacity: root.dragged === icon ? 0.35 : 1
            onDraggingChanged: if (dragging) root.drag(icon, true)
            onPointerChanged: root.track(icon)
            onDropped: root.drop(icon, true)
            onDragCanceled: root.drop(icon, false)
            Component.onDestruction: root.drop(icon, false)
            onActivated: ShellState.closeAll()
            onMenuRequested: {
                menu.item = item;
                menu.target = icon;
                menu.open = true;
            }
        }
    }

    // Menú de un ícono que está a la vista en la barra.
    BarPopup {
        id: menu

        property var item: null

        bar: root.bar
        target: chevron
        grabFocus: true
        canvas: Qt.size(240 + Theme.padding * 2, Math.min(560, root.bar.screen.height - root.bar.strip - 24))

        Loader {
            active: menu.open && menu.item !== null
            sourceComponent: TrayMenu {
                item: menu.item
                pinned: root.isPinned(menu.item)
                maxHeight: menu.canvas.height - Theme.padding * 2
                onDone: menu.open = false
                onPinToggled: {
                    menu.open = false;
                    root.togglePin(menu.item);
                }
            }
        }
    }

    // Panel de un módulo que está en el drawer.
    BarPopup {
        id: panel
        property string module: ""
        bar: root.bar
        target: chevron
        grabFocus: true
        canvas: Qt.size(300 + Theme.padding * 2, 420)

        // Uno solo, para que tome el tamaño del panel que muestra.
        Loader {
            active: panel.open
            sourceComponent: panel.module === "battery" ? batteryPanel : keyboardPanel
        }
        Component { id: batteryPanel; BatteryPanel { onDone: panel.open = false } }
        Component { id: keyboardPanel; KeyboardPanel { onDone: panel.open = false } }
    }

    BarPopup {
        id: drawer
        // Abierto por un arrastre desde la barra: sin foco, se cierra solo.
        property bool loose: false
        bar: root.bar
        target: chevron
        grabFocus: !loose
        onOpenChanged: if (!open) {
            itemMenu.open = false;
            loose = false;
            if (root.dragged && !root.fromBar)
                root.drop(root.dragged, false);
        }
        Timer {
            interval: 900
            running: drawer.loose && root.dragged === null && !drawer.hovered && !itemMenu.open
            onTriggered: drawer.open = false
        }

        Item {
            id: body
            // Ícono bajo el puntero, para mostrar su nombre.
            property Item pointed: null
            width: grid.width
            height: grid.height

            Grid {
                id: grid
                columns: Math.max(1, Math.min(5, root.stored + (slot.visible ? 1 : 0)))
                spacing: 4

                Repeater {
                    model: ScriptModel { values: root.hidden }
                    TrayIcon {
                        id: hiddenIcon
                        required property var modelData
                        item: modelData
                        iconSize: 20
                        width: 40
                        height: 40
                        highlighted: itemMenu.open && itemMenu.target === hiddenIcon
                        movable: true
                        opacity: root.dragged === hiddenIcon ? 0.35 : 1
                        onDraggingChanged: if (dragging) root.drag(hiddenIcon, false)
                        onPointerChanged: root.track(hiddenIcon)
                        onDropped: root.drop(hiddenIcon, true)
                        onDragCanceled: root.drop(hiddenIcon, false)
                        Component.onDestruction: {
                            root.drop(hiddenIcon, false);
                            if (body.pointed === hiddenIcon)
                                body.pointed = null;
                            if (itemMenu.target === hiddenIcon) {
                                itemMenu.open = false;
                                itemMenu.target = null;
                            }
                        }
                        onHoveredChanged: {
                            if (hovered)
                                body.pointed = hiddenIcon;
                            else if (body.pointed === hiddenIcon)
                                body.pointed = null;
                        }
                        onMenuRequested: {
                            // KWin exige que el menú sea el último popup abierto.
                            tip.shown = false;
                            itemMenu.pinned = root.isPinned(item);
                            itemMenu.show(hiddenIcon);
                        }
                        onActivated: drawer.open = false
                    }
                }
                Repeater {
                    model: ScriptModel { values: root.modules }
                    DrawerModule {
                        id: stored
                        required property string modelData
                        module: modelData
                        opacity: root.dragged === stored ? 0.35 : 1
                        onDraggingChanged: if (dragging) root.drag(stored, false)
                        onPointerChanged: root.track(stored)
                        onDropped: root.drop(stored, true)
                        onDragCanceled: root.drop(stored, false)
                        onClicked: root.openModule(module)
                        onHoveredChanged: {
                            if (hovered)
                                body.pointed = stored;
                            else if (body.pointed === stored)
                                body.pointed = null;
                        }
                        Component.onDestruction: {
                            root.drop(stored, false);
                            if (body.pointed === stored)
                                body.pointed = null;
                        }
                    }
                }
                // Lugar para el que llega desde la barra.
                Item {
                    id: slot
                    visible: drawer.loose && (root.dragged !== null || root.stored === 0)
                    width: 40
                    height: 40
                }
            }
        }

        // Un clic en el drawer, fuera del menú, cierra solo el menú.
        MouseArea {
            parent: body.parent.parent
            anchors.fill: parent
            z: itemMenu.open ? 1 : -1
            enabled: itemMenu.open
            acceptedButtons: Qt.LeftButton
            onPressed: itemMenu.open = false
        }
    }

    PopupWindow {
        id: tip
        property bool shown: false
        readonly property Item target: drawer.open && !itemMenu.open && !root.dragged ? body.pointed : null
        onTargetChanged: {
            shown = false;
            if (target)
                tipTimer.restart();
            else
                tipTimer.stop();
        }
        visible: shown && target !== null
        color: "transparent"
        implicitWidth: tipLabel.width + 20
        implicitHeight: tipLabel.height + 12
        mask: Region {}
        anchor {
            item: tip.target
            edges: root.bar.position === "top" ? Edges.Bottom : Edges.Top
            gravity: root.bar.position === "top" ? Edges.Bottom : Edges.Top
            adjustment: PopupAdjustment.SlideX
        }
        Timer {
            id: tipTimer
            interval: 400
            onTriggered: tip.shown = true
        }
        Surface {
            anchors.fill: parent
            radius: Theme.radiusSmall
            color: Qt.rgba(Theme.popup.r, Theme.popup.g, Theme.popup.b, 1)
            Label {
                id: tipLabel
                anchors.centerIn: parent
                width: Math.min(implicitWidth, 280)
                text: tip.target?.title ?? ""
            }
        }
    }

    TrayPopup {
        id: itemMenu
        bar: root.bar
        drawer: drawer
        onDone: drawer.open = false
        onPinToggled: item => {
            open = false;
            // Fijarlo lo saca del drawer; el último lo deja vacío.
            if (root.stored <= 1)
                drawer.open = false;
            root.togglePin(item);
        }
    }
}

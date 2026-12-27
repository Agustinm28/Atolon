import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.components
import qs.config
import qs.services
import qs.tray

// Íconos elegidos a la vista y un drawer con el resto.
Grid {
    id: root

    required property var bar

    readonly property var items: SystemTray.items.values
    readonly property var shown: items.filter(i => isPinned(i) || i.status === Status.NeedsAttention)
    readonly property var hidden: items.filter(i => !shown.includes(i))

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

    // Con columnas de más, Grid suma una separación al final.
    rows: bar.vertical ? -1 : 1
    columns: bar.vertical ? 1 : -1
    spacing: BarMetrics.gap
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter

    Pressable {
        id: chevron
        visible: root.hidden.length > 0
        width: root.bar.vertical ? root.bar.cell : BarMetrics.slot
        height: root.bar.vertical ? BarMetrics.slot : root.bar.cell
        highlighted: drawer.open
        onClicked: drawer.toggle()

        Symbol {
            anchors.centerIn: parent
            font.pixelSize: BarMetrics.glyph
            text: ({ bottom: "keyboard_arrow_up", top: "keyboard_arrow_down", left: "keyboard_arrow_right", right: "keyboard_arrow_left" })[root.bar.position]
        }
    }

    Repeater {
        model: root.shown

        TrayIcon {
            id: icon
            required property var modelData
            item: modelData
            iconSize: BarMetrics.trayIcon
            width: root.bar.vertical ? root.bar.cell : BarMetrics.slot
            height: root.bar.vertical ? BarMetrics.slot : root.bar.cell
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

    BarPopup {
        id: drawer
        bar: root.bar
        target: chevron
        grabFocus: true
        onOpenChanged: if (!open) itemMenu.open = false

        Item {
            id: body
            // Ícono bajo el puntero, para mostrar su nombre.
            property Item pointed: null
            width: grid.width
            height: grid.height

            Grid {
                id: grid
                columns: Math.max(1, Math.min(5, root.hidden.length))
                spacing: 4

                Repeater {
                    model: root.hidden
                    TrayIcon {
                        id: hiddenIcon
                        required property var modelData
                        item: modelData
                        iconSize: 20
                        width: 40
                        height: 40
                        highlighted: itemMenu.open && itemMenu.target === hiddenIcon
                        Component.onDestruction: {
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
        readonly property Item target: drawer.open && !itemMenu.open ? body.pointed : null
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
            if (root.hidden.length <= 1)
                drawer.open = false;
            root.togglePin(item);
        }
    }
}

import QtQuick
import Quickshell.Services.SystemTray
import qs.components
import qs.config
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

    columns: bar.vertical ? 1 : 100
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter

    Pressable {
        id: chevron
        visible: root.hidden.length > 0
        width: root.bar.vertical ? root.bar.cell : 28
        height: root.bar.vertical ? 28 : root.bar.cell
        highlighted: popup.open && popup.fromDrawer
        onClicked: {
            if (popup.open || Date.now() - popup.closedAt < 250) {
                popup.open = false;
                return;
            }
            popup.fromDrawer = true;
            popup.item = null;
            popup.target = chevron;
            popup.open = true;
        }

        Symbol {
            anchors.centerIn: parent
            text: ({ bottom: "keyboard_arrow_up", top: "keyboard_arrow_down", left: "keyboard_arrow_right", right: "keyboard_arrow_left" })[root.bar.position]
        }
    }

    Repeater {
        model: root.shown

        TrayIcon {
            id: icon
            required property var modelData
            item: modelData
            width: root.bar.vertical ? root.bar.cell : 30
            height: root.bar.vertical ? 30 : root.bar.cell
            onMenuRequested: {
                popup.fromDrawer = false;
                popup.item = item;
                popup.target = icon;
                popup.open = true;
            }
        }
    }

    BarPopup {
        id: popup

        property bool fromDrawer: true
        // El mismo clic que cierra el popup no debe volver a abrirlo.
        property double closedAt: 0
        // Ícono cuyo menú se muestra; null: la cuadrícula del drawer.
        property var item: null

        bar: root.bar
        target: chevron
        grabFocus: true
        canvas: Qt.size(280, Math.min(560, root.bar.screen.height - root.bar.strip - 24))
        onOpenChanged: if (!open) closedAt = Date.now()

        Loader {
            active: popup.open
            sourceComponent: popup.item ? menu : drawer
        }
    }

    Component {
        id: menu
        Flickable {
            width: 260
            height: Math.min(contentHeight, popup.canvas.height - Theme.padding * 2)
            contentHeight: trayMenu.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            TrayMenu {
                id: trayMenu
                item: popup.item
                canGoBack: popup.fromDrawer
                pinned: root.isPinned(popup.item)
                onBack: popup.item = null
                onDone: popup.open = false
                onPinToggled: {
                    const item = popup.item;
                    popup.open = false;
                    root.togglePin(item);
                }
            }
        }
    }

    Component {
        id: drawer
        Column {
            id: column
            property string hint: ""
            spacing: 4
            width: Math.max(grid.width, 150)

            Grid {
                id: grid
                anchors.horizontalCenter: parent.horizontalCenter
                columns: 5

                Repeater {
                    model: root.hidden
                    TrayIcon {
                        required property var modelData
                        item: modelData
                        iconSize: 22
                        width: 48
                        height: 44
                        onHoveredChanged: {
                            if (hovered)
                                column.hint = title;
                            else if (column.hint === title)
                                column.hint = "";
                        }
                        onMenuRequested: popup.item = item
                        onActivated: popup.open = false
                    }
                }
            }
            Label {
                width: parent.width
                height: 18
                horizontalAlignment: Text.AlignHCenter
                text: column.hint
                color: Theme.textMuted
            }
        }
    }
}

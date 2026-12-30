import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Ocupa toda la pantalla para detectar los clics fuera del panel.
Scope {
    id: root

    required property var bar

    function close(): void {
        ShellState.menuScreen = "";
    }
    function launch(entry: var): void {
        Desktop.launch(entry.id);
        close();
    }

    // Los clics en los demás monitores también cierran el menú.
    Backdrop { except: root.bar.screen.name; onPressed: root.close() }

    PanelWindow {
        id: window

        screen: root.bar.screen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        anchors { left: true; right: true; top: true; bottom: true }
        WlrLayershell.namespace: "atolon-menu"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        mask: Region {
            width: window.width
            height: window.height
            BarCutout { screenName: root.bar.screen.name }
        }

        BackgroundEffect.blurRegion: Region {
            x: panel.x
            y: panel.y
            width: Theme.blur ? panel.width : 0
            height: Theme.blur ? panel.height : 0
            radius: Theme.radius
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: root.close()
        }

        Surface {
            id: panel

            property int folder: -1
            property point folderAt
            readonly property string query: input.text.trim()
            readonly property int columns: Math.max(3, Config.menu.columns)
            readonly property real cellWidth: Math.floor(body.width / columns)
            readonly property int gap: root.bar.strip + 8
            // El menú se alinea con la sección que contiene el botón de inicio.
            readonly property string side: Array.from(Config.bar.start).includes("launcher") ? "start"
                : Array.from(Config.bar.end).includes("launcher") ? "end" : "center"

            function along(total: real, size: real): real {
                return side === "start" ? 8 : side === "end" ? total - size - 8 : Math.round((total - size) / 2);
            }

            color: Theme.popup
            width: Math.min(Config.menu.width, window.width - (root.bar.vertical ? gap : 8) - 8)
            height: Math.min(Config.menu.height, window.height - (root.bar.vertical ? 8 : gap) - 8)
            x: root.bar.position === "left" ? gap
                : root.bar.position === "right" ? window.width - width - gap
                : along(window.width, width)
            y: root.bar.position === "top" ? gap
                : root.bar.position === "bottom" ? window.height - height - gap
                : along(window.height, height)

            NumberAnimation on opacity {
                from: 0
                to: 1
                duration: Theme.animation
                easing.type: Easing.OutCubic
            }

            // Evita que los clics en zonas vacías cierren el menú.
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

            Rectangle {
                id: field
                x: 20
                y: 18
                width: parent.width - 40
                height: 40
                radius: Math.min(height / 2, Theme.radius + 6)
                color: Theme.surface
                border.width: 1
                border.color: Theme.border

                // Todo el campo, menos la cruz, se usa para escribir.
                MouseArea {
                    width: input.x + input.width
                    height: parent.height
                    cursorShape: Qt.IBeamCursor
                    onPressed: input.forceActiveFocus()
                }
                Symbol {
                    id: glass
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "search"
                    color: Theme.accent
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    x: input.x
                    visible: input.text === ""
                    text: I18n.tr("Buscar apps, ajustes y archivos")
                    color: Theme.textMuted
                    font.pixelSize: input.font.pixelSize
                }
                TextInput {
                    id: input
                    anchors.verticalCenter: parent.verticalCenter
                    x: 46
                    width: parent.width - x - (erase.visible ? 44 : 16)
                    focus: true
                    clip: true
                    selectByMouse: true
                    color: Theme.text
                    selectionColor: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 2
                    HoverHandler { cursorShape: Qt.IBeamCursor }
                    onTextChanged: {
                        contextMenu.hide();
                        if (text)
                            panel.folder = -1;
                    }

                    Keys.onPressed: event => {
                        const list = results.item;
                        if (event.key === Qt.Key_Escape) {
                            if (contextMenu.visible) contextMenu.hide();
                            else if (text) text = "";
                            else if (panel.folder >= 0) panel.folder = -1;
                            else root.close();
                        } else if (list && event.key === Qt.Key_Down) {
                            list.incrementCurrentIndex();
                        } else if (list && event.key === Qt.Key_Up) {
                            list.decrementCurrentIndex();
                        } else if (list && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                            list.accept();
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }
                }
                Pressable {
                    id: erase
                    visible: input.text !== ""
                    x: parent.width - width - 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28
                    height: 28
                    radius: Math.min(height / 2, Theme.radiusSmall)
                    onClicked: {
                        input.text = "";
                        input.forceActiveFocus();
                    }
                    Symbol { anchors.centerIn: parent; text: "close"; font.pixelSize: 18; color: Theme.textMuted }
                }
            }

            Item {
                id: body
                x: 20
                y: 74
                width: parent.width - 40
                height: footer.y - y - 8

                // Se conserva detrás de los resultados para no perder el desplazamiento.
                HomeView {
                    anchors.fill: parent
                    visible: panel.query === ""
                    columns: panel.columns
                    cellWidth: panel.cellWidth
                    onOpenFolder: (index, item) => {
                        panel.folderAt = item.mapToItem(panel, item.width / 2, item.height / 2);
                        panel.folder = index;
                    }
                    onLaunch: entry => root.launch(entry)
                    onMenuRequested: (entry, item, x, y) => contextMenu.showApp(entry, item, x, y)
                }
                Loader {
                    id: results
                    anchors.fill: parent
                    active: panel.query !== ""
                    sourceComponent: ResultsView {
                        query: panel.query
                        onLaunch: entry => root.launch(entry)
                        onClose: root.close()
                        onSearchEverywhere: {
                            Desktop.searchEverywhere(panel.query);
                            root.close();
                        }
                        onMenuRequested: (entry, item, x, y) => contextMenu.showApp(entry, item, x, y)
                    }
                }
            }

            Item {
                id: footer
                y: parent.height - height
                width: parent.width
                height: 60

                Rectangle { width: parent.width; height: 1; color: Theme.border }

                ClippingRectangle {
                    id: avatar
                    x: 24
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    radius: 16
                    color: Theme.surface

                    Symbol { anchors.centerIn: parent; visible: face.status !== Image.Ready; text: "person" }
                    Image {
                        id: face
                        anchors.fill: parent
                        source: Desktop.userIcon
                        sourceSize: Qt.size(64, 64)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 68
                    text: Desktop.userName
                }
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 20
                    spacing: 4

                    Pressable {
                        width: 36
                        height: 36
                        onClicked: {
                            Desktop.openAtolonSettings("");
                            root.close();
                        }
                        Symbol { anchors.centerIn: parent; text: "settings" }
                    }
                    Pressable {
                        id: power
                        width: 36
                        height: 36
                        onClicked: contextMenu.show([
                            { text: I18n.tr("Bloquear"), icon: "lock", run: () => { root.close(); Desktop.lock(); } },
                            { text: I18n.tr("Suspender"), icon: "bedtime", run: () => { root.close(); Desktop.suspend(); } },
                            { text: I18n.tr("Cerrar sesión"), icon: "logout", run: () => { root.close(); Desktop.prompt("promptLogout"); } },
                            { text: I18n.tr("Reiniciar"), icon: "restart_alt", run: () => { root.close(); Desktop.prompt("promptReboot"); } },
                            { text: I18n.tr("Apagar"), icon: "power_settings_new", run: () => { root.close(); Desktop.prompt("promptShutDown"); } }
                        ], power, 0, 0)
                        Symbol { anchors.centerIn: parent; text: "power_settings_new" }
                    }
                }
            }

            Loader {
                anchors.fill: parent
                active: panel.folder >= 0
                sourceComponent: FolderView {
                    folder: panel.folder
                    origin: panel.folderAt
                    maxColumns: Math.floor((panel.width - 48) / 98)
                    onClosed: panel.folder = -1
                    onReleased: input.forceActiveFocus()
                    onLaunch: entry => root.launch(entry)
                    onMenuRequested: (entry, item, x, y) => contextMenu.showApp(entry, item, x, y)
                }
            }

            // Menú contextual dentro del panel.
            Item {
                id: contextMenu

                property point at
                function show(entries: var, item: Item, x: real, y: real): void {
                    list.entries = entries;
                    at = item.mapToItem(panel, x, y);
                    visible = true;
                }
                function showApp(entry: var, item: Item, x: real, y: real): void {
                    const id = entry.id;
                    const pinned = Pins.has(id);
                    const onBar = Pins.isOnBar(id);
                    const folder = panel.query === "" ? panel.folder : -1;
                    const entries = [{ text: I18n.tr("Abrir"), icon: "open_in_new", run: () => root.launch(entry) }];
                    for (const action of Array.from(entry.actions).slice(0, 6))
                        entries.push({ text: action.name, icon: "chevron_right", run: () => { Desktop.run(action.command); root.close(); } });
                    entries.push({ text: pinned ? I18n.tr("Desfijar del menú") : I18n.tr("Fijar al menú"), icon: "keep", run: () => pinned ? Pins.unpin(id) : Pins.pin(id) });
                    entries.push({ text: onBar ? I18n.tr("Desfijar de la barra") : I18n.tr("Fijar a la barra"), icon: "dock_to_bottom", run: () => Pins.setOnBar(id, !onBar) });
                    if (folder >= 0)
                        entries.push({ text: I18n.tr("Sacar de la carpeta"), icon: "folder_off", run: () => Pins.takeOut(folder, id) });
                    show(entries, item, x, y);
                }
                function hide(): void { visible = false; }

                anchors.fill: parent
                visible: false

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onPressed: contextMenu.hide()
                }
                Surface {
                    id: box
                    x: Math.max(8, Math.min(panel.width - width - 8, contextMenu.at.x))
                    y: Math.max(8, Math.min(panel.height - height - 8, contextMenu.at.y))
                    color: Qt.rgba(Theme.popup.r, Theme.popup.g, Theme.popup.b, 1)
                    width: list.width + Theme.padding * 2
                    height: list.height + Theme.padding * 2

                    MenuList {
                        id: list
                        x: Theme.padding
                        y: Theme.padding
                        onPicked: entry => {
                            contextMenu.hide();
                            entry.run();
                        }
                    }
                }
            }
        }
    }
}

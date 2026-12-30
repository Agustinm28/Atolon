import QtQuick
import Quickshell
import Quickshell.Wayland
import org.kde.kitemmodels
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Historial del portapapeles. Elegir un elemento lo deja listo para pegar.
Scope {
    id: root

    required property var screen

    function close(): void {
        ShellState.clipboardScreen = "";
    }

    Backdrop { except: root.screen.name; onPressed: root.close() }

    PanelWindow {
        id: window

        screen: root.screen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        anchors { left: true; right: true; top: true; bottom: true }
        WlrLayershell.namespace: "atolon-clipboard"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        mask: Region {
            width: window.width
            height: window.height
            BarCutout { screenName: root.screen.name }
        }

        BackgroundEffect.blurRegion: Region {
            x: panel.x
            y: panel.y
            width: Theme.blur ? panel.width : 0
            height: Theme.blur ? panel.height : 0
            radius: Theme.radius
        }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: root.close() }

        Surface {
            id: panel

            readonly property string position: Config.bar.position
            readonly property int gap: Config.bar.thickness + (Config.bar.mode === "full" ? 0 : Config.bar.margin) + 8

            // Centro del botón a lo largo de la barra; sin botón, va a la esquina.
            property real center: -1
            Component.onCompleted: {
                const button = ShellState.bars[root.screen.name]?.clipboardButton;
                if (!button)
                    return;
                const p = button.mapToItem(null, button.width / 2, button.height / 2);
                center = position === "left" || position === "right" ? p.y : p.x;
            }
            function along(edge: real, size: real): real {
                return center < 0 ? edge - size - 12 : Math.round(Math.max(12, Math.min(edge - size - 12, center - size / 2)));
            }

            color: Theme.popup
            width: 380
            height: Math.min(520, window.height - gap - 8)
            x: position === "left" ? gap : position === "right" ? window.width - width - gap : along(window.width, width)
            y: position === "top" ? gap : position === "bottom" ? window.height - height - gap : along(window.height, height)

            NumberAnimation on opacity { from: 0; to: 1; duration: Theme.animation; easing.type: Easing.OutCubic }

            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

            Rectangle {
                x: 12
                y: 12
                width: tools.x - x - 6
                height: 36
                radius: Theme.radiusSmall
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
                Symbol { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "search"; color: Theme.accent }
                Label { x: 40; anchors.verticalCenter: parent.verticalCenter; visible: input.text === ""; text: I18n.tr("Buscar en el portapapeles"); color: Theme.textMuted }
                TextInput {
                    id: input
                    x: 40
                    width: parent.width - x - (erase.visible ? 38 : 10)
                    anchors.verticalCenter: parent.verticalCenter
                    focus: true
                    clip: true
                    selectByMouse: true
                    color: Theme.text
                    selectionColor: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 1
                    HoverHandler { cursorShape: Qt.IBeamCursor }
                    onTextChanged: list.currentIndex = 0

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            if (text) text = "";
                            else root.close();
                        } else if (event.key === Qt.Key_Down) {
                            list.incrementCurrentIndex();
                        } else if (event.key === Qt.Key_Up) {
                            list.decrementCurrentIndex();
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (list.currentItem) list.currentItem.picked();
                        } else if (event.key === Qt.Key_Delete && cursorPosition === text.length) {
                            if (list.currentItem) list.currentItem.removed();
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
                    width: 26
                    height: 26
                    onClicked: {
                        input.text = "";
                        input.forceActiveFocus();
                    }
                    Symbol { anchors.centerIn: parent; text: "close"; font.pixelSize: 16; color: Theme.textMuted }
                }
            }
            Row {
                id: tools
                x: parent.width - width - 12
                y: 12
                Pressable {
                    width: 36
                    height: 36
                    highlighted: proxy.starred
                    onClicked: proxy.starred = !proxy.starred
                    Symbol { anchors.centerIn: parent; text: "keep"; color: proxy.starred ? Theme.accent : Theme.text }
                }
                // Klipper pide confirmación en su propia ventana, que el panel taparía.
                Pressable {
                    width: 36
                    height: 36
                    visible: (ClipboardHistory.model?.count ?? 0) > 0
                    onClicked: {
                        root.close();
                        ClipboardHistory.model.clearHistory();
                    }
                    Symbol { anchors.centerIn: parent; text: "delete_sweep" }
                }
            }

            ListView {
                id: list
                x: 12
                y: 58
                width: parent.width - 24
                height: parent.height - y - 12
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                Scroller { view: list; inset: -12 }

                model: KSortFilterProxyModel {
                    id: proxy
                    property bool starred: false
                    sourceModel: ClipboardHistory.model
                    filterRoleName: "display"
                    filterString: input.text
                    filterCaseSensitivity: Qt.CaseInsensitive
                    onStarredChanged: if (sourceModel) sourceModel.starredOnly = starred
                }

                delegate: ClipboardItem {
                    width: list.width
                    selected: ListView.isCurrentItem
                    onHoveredChanged: if (hovered) list.currentIndex = index
                    onPicked: {
                        // Moverlo destruye este elemento: primero se cierra.
                        const id = uuid;
                        root.close();
                        ClipboardHistory.model.moveToTop(id);
                    }
                    onRemoved: {
                        const id = uuid;
                        // Con los fijados, Klipper abriría una confirmación.
                        if (model.starred)
                            model.starred = false;
                        ClipboardHistory.model.remove(id);
                    }
                }
            }
            Column {
                anchors.centerIn: list
                visible: list.count === 0
                spacing: 8
                Symbol { anchors.horizontalCenter: parent.horizontalCenter; text: "content_paste"; font.pixelSize: 32; color: Theme.textMuted }
                Label {
                    width: list.width - 40
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    color: Theme.textMuted
                    text: !ClipboardHistory.available ? I18n.tr("Disponible cuando Atolon reemplaza al panel de Plasma")
                        : input.text ? I18n.tr("Sin resultados") : proxy.starred ? I18n.tr("No hay elementos fijados") : I18n.tr("Lo que copies va a aparecer acá")
                }
            }
        }

        // Los fijados son un filtro del modelo compartido: se restablece al cerrar.
        Component.onDestruction: if (ClipboardHistory.model) ClipboardHistory.model.starredOnly = false
    }
}

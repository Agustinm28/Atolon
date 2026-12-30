import QtQuick
import qs.components
import qs.config

// Botón con el valor elegido que abre sus opciones en un menú flotante:
// [{ value, text, note? }]. La página no se mueve; una lista larga se desplaza adentro.
Pressable {
    id: root

    property var options: []
    property var current
    property string text: options.find(o => o.value === current)?.text ?? "—"
    property real maxWidth: 320
    // Con texto, el menú empieza con un buscador.
    property string searchText: ""
    property string emptyText: ""
    // Cada opción se escribe con la tipografía que nombra.
    property bool fonts: false
    property bool open: false
    // Quién tenía el teclado antes de abrir.
    property Item before: null
    signal opening
    signal picked(var value)

    function show(): void {
        opening();
        before = root.Window.activeFocusItem;
        search.text = "";
        sheet.place();
        open = true;
        sheet.at = sheet.found.findIndex(o => o.value === current);
        list.positionViewAtIndex(Math.max(0, sheet.at), ListView.Center);
        (searchText ? search : sheet).forceActiveFocus();
    }
    function close(): void {
        if (!open)
            return;
        open = false;
        before?.forceActiveFocus();
        before = null;
    }
    function pick(option: var): void {
        if (!option)
            return;
        const changed = option.value !== current;
        const value = option.value;
        close();
        if (changed)
            picked(value);
    }

    width: Math.min(maxWidth, value.implicitWidth + 46)
    height: 34
    filled: true
    highlighted: open
    onClicked: show()
    onVisibleChanged: if (!visible) close()

    Label { id: value; x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 46; text: root.text }
    Symbol { x: parent.width - width - 8; anchors.verticalCenter: parent.verticalCenter; text: root.open ? "expand_less" : "expand_more"; font.pixelSize: 18; color: Theme.textMuted }

    FontMetrics { id: metrics; font: value.font }

    // Cubre la ventana entera: un clic afuera cierra el menú.
    FocusScope {
        id: sheet

        property int at: -1
        // Con las flechas, la lista se mueve bajo el puntero sin que este elija.
        property bool keys: false
        property real rightEdge: 0
        property real upEdge: 0
        property real downEdge: 0
        readonly property var found: {
            const query = search.text.trim().toLowerCase();
            return query ? root.options.filter(o => o.text.toLowerCase().includes(query)) : root.options;
        }
        readonly property real head: root.searchText ? 42 : 0
        readonly property real wanted: head + Math.max(1, root.searchText ? 8 : Math.min(8, found.length)) * 38 - 4 + 12
        readonly property real below: height - downEdge - 12
        readonly property bool up: below < wanted && upEdge - 12 > below

        function place(): void {
            const corner = root.mapToItem(root.Window.contentItem, 0, 0);
            rightEdge = corner.x + root.width;
            upEdge = corner.y - 4;
            downEdge = corner.y + root.height + 4;
        }
        function follow(): void {
            const index = pointer.containsMouse ? list.indexAt(5, pointer.mouseY + list.contentY) : -1;
            if (index >= 0)
                at = index;
        }
        function key(event: var): void {
            const step = { [Qt.Key_Down]: 1, [Qt.Key_Up]: -1, [Qt.Key_PageDown]: 7, [Qt.Key_PageUp]: -7 }[event.key];
            if (step) {
                keys = true;
                at = Math.max(0, Math.min(found.length - 1, at + step));
                list.positionViewAtIndex(at, ListView.Contain);
            } else if (event.key === Qt.Key_Escape) {
                root.close();
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.pick(found[at]);
            } else {
                return;
            }
            event.accepted = true;
        }

        parent: root.open ? root.Window.contentItem : root
        width: parent?.width ?? 0
        height: parent?.height ?? 0
        z: 100
        visible: root.open
        // Al cambiar el tamaño de la ventana, el botón ya no está donde estaba.
        onWidthChanged: if (visible) root.close()
        onHeightChanged: if (visible) root.close()
        Keys.onPressed: event => key(event)

        MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onPressed: root.close(); onWheel: wheel => wheel.accepted = true }

        Rectangle {
            id: panel
            readonly property real widest: root.options.reduce((most, o) => Math.max(most, metrics.advanceWidth(o.text ?? "") + (o.note ? metrics.advanceWidth(o.note) + 16 : 0)), 0)
            width: Math.min(sheet.width - 24, Math.max(root.width, 200, Math.min(420, Math.ceil(widest * (root.fonts ? 1.2 : 1)) + 80)))
            height: Math.min(sheet.wanted, sheet.up ? sheet.upEdge - 12 : sheet.below)
            x: Math.max(12, sheet.rightEdge - width)
            y: sheet.up ? sheet.upEdge - height : sheet.downEdge
            radius: Theme.radiusSmall + (Theme.radiusSmall > 0 ? 4 : 0)
            color: Qt.rgba(Theme.popup.r, Theme.popup.g, Theme.popup.b, 1)
            border.width: 1
            border.color: Theme.border
            opacity: root.open ? 1 : 0
            Behavior on opacity { enabled: root.open; NumberAnimation { duration: Theme.animation / 2 } }

            MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.AllButtons }

            Rectangle {
                visible: root.searchText !== ""
                x: 6
                y: 6
                width: parent.width - 12
                height: 34
                radius: Theme.radiusSmall
                color: Theme.surface
                border.width: 1
                border.color: search.activeFocus ? Theme.accent : Theme.border

                Symbol { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "search"; font.pixelSize: 18; color: Theme.textMuted }
                Label { x: 34; anchors.verticalCenter: parent.verticalCenter; visible: search.text === ""; text: root.searchText; color: Theme.textMuted }
                TextInput {
                    id: search
                    x: 34
                    width: parent.width - x - 10
                    height: parent.height
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    selectByMouse: true
                    color: Theme.text
                    selectionColor: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    HoverHandler { cursorShape: Qt.IBeamCursor }
                    onTextEdited: {
                        sheet.keys = true;
                        sheet.at = 0;
                        list.positionViewAtBeginning();
                    }
                    Keys.priority: Keys.BeforeItem
                    Keys.onPressed: event => sheet.key(event)
                }
            }
            Label {
                visible: sheet.found.length === 0
                x: 16
                y: sheet.head + 16
                text: root.emptyText
                color: Theme.textMuted
            }
            ListView {
                id: list
                x: 6
                y: 6 + sheet.head
                width: parent.width - 12
                height: parent.height - y - 6
                clip: true
                // Sin espacio, dos opciones seguidas se funden al pasar el puntero.
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                // Solo se cargan las letras de las que están a la vista.
                model: root.open ? sheet.found : []
                onContentYChanged: if (!sheet.keys) sheet.follow()
                Scroller { id: scroller; view: list; onScrolled: sheet.keys = false }

                delegate: Rectangle {
                    id: option
                    required property var modelData
                    required property int index
                    width: list.width - (scroller.needed ? 14 : 0)
                    height: 34
                    radius: Theme.radiusSmall
                    color: sheet.at !== index ? "transparent" : pointer.pressed ? Theme.surfacePressed : Theme.surfaceHover
                    Label {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: side.x - x - 8
                        text: option.modelData.text ?? ""
                        font.family: root.fonts ? option.modelData.text : Theme.fontFamily
                        font.pixelSize: Theme.fontSize + (root.fonts ? 2 : 0)
                    }
                    Label { id: side; anchors.verticalCenter: parent.verticalCenter; x: parent.width - width - 34; text: option.modelData.note ?? ""; color: Theme.textMuted }
                    Symbol { x: parent.width - width - 8; anchors.verticalCenter: parent.verticalCenter; visible: option.modelData.value === root.current; text: "check"; font.pixelSize: 18; color: Theme.accent }
                }
            }
            MouseArea {
                id: pointer
                anchors { fill: list; rightMargin: scroller.needed ? 14 : 0 }
                hoverEnabled: true
                onPositionChanged: {
                    sheet.keys = false;
                    sheet.follow();
                }
                onClicked: event => root.pick(sheet.found[list.indexAt(5, event.y + list.contentY)])
            }
        }
    }
}

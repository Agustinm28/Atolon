import QtQuick
import qs.components
import qs.config

// Selector de tipografía: la lista se despliega debajo de la fila, con un
// buscador, y cada nombre se ve con su propia letra.
Column {
    id: root

    property string title: ""
    property string note: ""
    property string current: ""
    property bool open: false
    // Se leen al abrir. Las de símbolos no sirven para texto.
    property var families: []
    readonly property var found: {
        const query = search.text.trim().toLowerCase();
        return families.filter(f => f.toLowerCase().includes(query));
    }
    signal picked(string value)

    function toggle(): void {
        if (!open) {
            const all = new Set(Qt.fontFamilies());
            // Cada grosor figura también como otra familia: «Inter», «Inter Black»…
            const weight = /\s+(thin|(extra|ultra|semi|demi)? ?(light|bold)|regular|book|medium|black|heavy)$/i;
            families = Array.from(all)
                .filter(f => f === current || !/^[.@]|symbols|emoji|icons|icomoon|awesome|barcode|dingbats/i.test(f) && !all.has(f.replace(weight, "").trim() === f ? "" : f.replace(weight, "").trim()))
                .sort((a, b) => a.localeCompare(b));
            search.text = "";
        }
        open = !open;
        if (open) {
            search.forceActiveFocus();
            list.positionViewAtIndex(Math.max(0, found.indexOf(current)), ListView.Center);
        }
    }
    function pick(family: string): void {
        if (family !== current)
            picked(family);
        open = false;
    }

    width: parent ? parent.width : 0

    Option {
        id: row
        title: root.title
        note: root.note

        Row {
            spacing: 6
            Label {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, row.width * 0.5)
                text: root.current
                color: Theme.textMuted
            }
            Symbol { text: root.open ? "expand_less" : "expand_more" }
        }
        Pressable {
            parent: row
            z: -1
            anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
            onClicked: root.toggle()
        }
    }
    Item {
        visible: root.open
        width: root.width
        height: 302

        Rectangle {
            x: 16
            width: parent.width - 32
            height: 34
            radius: Theme.radiusSmall
            color: Theme.surface
            border.width: 1
            border.color: search.activeFocus ? Theme.accent : Theme.border

            Symbol { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "search"; font.pixelSize: 18; color: Theme.textMuted }
            Label { x: 36; anchors.verticalCenter: parent.verticalCenter; visible: search.text === ""; text: I18n.tr("Buscar una tipografía"); color: Theme.textMuted }
            TextInput {
                id: search
                x: 36
                width: parent.width - x - 10
                height: parent.height
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                selectByMouse: true
                color: Theme.text
                selectionColor: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                onTextEdited: list.positionViewAtBeginning()
                onAccepted: if (root.found.length > 0) root.pick(root.found[0])
                Keys.onEscapePressed: root.open = false
            }
        }
        Label {
            visible: root.found.length === 0
            x: 28
            y: 52
            text: I18n.tr("No hay ninguna con ese nombre")
            color: Theme.textMuted
        }
        ListView {
            id: list
            x: 16
            y: 42
            width: parent.width - 32
            height: 252
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // Solo se cargan las letras de las que están a la vista.
            model: root.open ? root.found : []
            Scroller { view: list }

            delegate: Pressable {
                id: option
                required property string modelData
                readonly property bool on: modelData === root.current
                width: list.width - 14
                height: 36
                highlighted: on
                onClicked: root.pick(modelData)
                Symbol { x: 8; anchors.verticalCenter: parent.verticalCenter; visible: option.on; text: "check"; font.pixelSize: 18; color: Theme.accent }
                Label {
                    x: 36
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 12
                    text: option.modelData
                    font.family: option.modelData
                    font.pixelSize: Theme.fontSize + 2
                }
            }
        }
    }
}

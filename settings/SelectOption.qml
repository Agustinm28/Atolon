import QtQuick
import qs.components
import qs.config

// Lista de opciones que se despliega debajo de la fila: [{ value, text, note? }].
Column {
    id: root

    property string title: ""
    property string note: ""
    property var options: []
    property var current
    property bool open: false
    readonly property var selected: options.find(o => o.value === current) ?? null
    signal picked(var value)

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
                text: root.selected?.text ?? "—"
                color: Theme.textMuted
            }
            Symbol { text: root.open ? "expand_less" : "expand_more" }
        }
        Pressable {
            parent: row
            z: -1
            anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
            onClicked: root.open = !root.open
        }
    }
    Repeater {
        model: root.open ? root.options : []
        Pressable {
            id: option
            required property var modelData
            readonly property bool on: modelData.value === root.current
            x: 16
            width: root.width - 32
            height: 36
            highlighted: on
            onClicked: {
                // Cerrar la lista destruye esta opción: se cierra al final.
                if (!on)
                    root.picked(modelData.value);
                root.open = false;
            }
            Symbol { x: 8; anchors.verticalCenter: parent.verticalCenter; visible: option.on; text: "check"; font.pixelSize: 18; color: Theme.accent }
            Label { x: 36; anchors.verticalCenter: parent.verticalCenter; width: side.x - x - 8; text: option.modelData.text }
            Label { id: side; anchors.verticalCenter: parent.verticalCenter; x: parent.width - width - 12; text: option.modelData.note ?? ""; color: Theme.textMuted }
        }
    }
    Item { width: 1; height: 8; visible: root.open }
}

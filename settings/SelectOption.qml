import QtQuick

// Fila con un menú de opciones: [{ value, text, note? }].
Option {
    id: root

    property var options: []
    property var current
    property bool locked: false
    signal picked(var value)

    DropMenu {
        enabled: !root.locked
        opacity: root.locked ? 0.5 : 1
        options: root.options
        current: root.current
        maxWidth: root.width * 0.5
        onPicked: value => root.picked(value)
    }
}

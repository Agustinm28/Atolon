import QtQuick

// Fila con un menú de opciones: [{ value, text, note? }].
Option {
    id: root

    property var options: []
    property var current
    signal picked(var value)

    DropMenu {
        options: root.options
        current: root.current
        maxWidth: root.width * 0.5
        onPicked: value => root.picked(value)
    }
}

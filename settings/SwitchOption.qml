import QtQuick
import qs.components
import qs.config

// Interruptor con descripción; responde al clic en cualquier parte de la fila.
Option {
    id: root
    property bool checked: false
    signal toggled(bool value)

    Toggle { checked: root.checked; onToggled: root.toggled(!root.checked) }

    Pressable {
        parent: root
        z: -1
        anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
        onClicked: root.toggled(!root.checked)
    }
}

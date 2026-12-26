import QtQuick
import qs.config

// Interruptor. No cambia solo: quien lo usa actualiza `checked`.
Rectangle {
    id: root

    property bool checked: false

    signal toggled

    width: 38
    height: 20
    radius: 10
    color: checked ? Theme.accent : Theme.surfaceHover

    Rectangle {
        x: root.checked ? parent.width - width - 3 : 3
        y: 3
        width: 14
        height: 14
        radius: 7
        color: root.checked ? Theme.accentText : Theme.text
        Behavior on x { NumberAnimation { duration: Theme.animation / 2 } }
    }
    MouseArea { anchors.fill: parent; onClicked: root.toggled() }
}

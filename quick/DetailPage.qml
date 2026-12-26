import QtQuick
import qs.components
import qs.config

// Página secundaria: título, interruptor opcional, lista desplazable y un
// acceso a la configuración completa de Plasma.
Item {
    id: root

    property string title: ""
    property bool switchable: false
    property bool checked: false
    property real maxHeight: 480
    property string settingsText: ""
    default property alias content: column.data

    signal back
    signal toggled
    signal settings

    implicitHeight: 44 + list.height + (settingsText ? 44 : 0)

    Pressable {
        y: 2
        width: 32
        height: 32
        onClicked: root.back()
        Symbol { anchors.centerIn: parent; text: "arrow_back" }
    }
    Label {
        x: 42
        y: 2
        height: 32
        verticalAlignment: Text.AlignVCenter
        text: root.title
        font.weight: Font.DemiBold
        font.pixelSize: Theme.fontSize + 2
    }
    Rectangle {
        visible: root.switchable
        x: parent.width - width - 6
        y: 8
        width: 38
        height: 20
        radius: 10
        color: root.checked ? Theme.accent : Theme.surfaceHover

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
    Flickable {
        id: list
        y: 44
        width: parent.width
        height: Math.min(contentHeight, root.maxHeight - 44 - (root.settingsText ? 44 : 0))
        contentHeight: column.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column { id: column; width: list.width }
    }
    Pressable {
        visible: root.settingsText !== ""
        y: parent.height - height
        width: parent.width
        height: 36
        onClicked: root.settings()
        Label { anchors.verticalCenter: parent.verticalCenter; x: 10; text: root.settingsText; color: Theme.textMuted }
    }
}

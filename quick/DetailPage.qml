import QtQuick
import qs.components
import qs.config

// Página secundaria: título, interruptor opcional, una lista desplazable, o dos
// lado a lado, y un acceso a la configuración completa de Plasma.
Item {
    id: root

    property string title: ""
    property bool switchable: false
    property bool checked: false
    property real maxHeight: 480
    property string settingsText: ""
    default property alias content: list.items
    // Con algo en `side`, se muestra en una segunda columna.
    property alias side: aside.items
    property bool split: false
    readonly property alias sideScrolls: aside.scrolls
    readonly property real listHeight: maxHeight - 44 - (settingsText ? 44 : 0)
    readonly property real bodyHeight: split ? Math.max(list.height, aside.height) : list.height

    signal back
    signal toggled
    signal settings

    implicitHeight: 44 + bodyHeight + (settingsText ? 44 : 0)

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
    Toggle {
        visible: root.switchable
        x: parent.width - width - 6
        y: 8
        checked: root.checked
        onToggled: root.toggled()
    }
    ScrollColumn {
        id: list
        y: 44
        width: root.split ? (parent.width - 25) / 2 : parent.width
        maxHeight: root.listHeight
    }
    Rectangle {
        visible: root.split
        x: list.width + 12
        y: 44
        width: 1
        height: root.bodyHeight
        color: Theme.border
    }
    ScrollColumn {
        id: aside
        visible: root.split
        x: parent.width - width
        y: 44
        width: list.width
        maxHeight: root.listHeight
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

import QtQuick
import Quickshell.Widgets
import qs.components
import qs.config

Pressable {
    id: root

    required property var item
    property int iconSize: 18
    // Se puede arrastrar entre la barra y el drawer.
    property bool movable: false
    readonly property string title: item.tooltipTitle || item.title || item.id

    signal menuRequested
    signal activated

    dragTarget: movable ? handle : null
    Item { id: handle }

    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
    onClicked: event => {
        if (event.button === Qt.MiddleButton) {
            item.secondaryActivate();
        } else if (item.hasMenu && (event.button === Qt.RightButton || item.onlyMenu)) {
            menuRequested();
        } else if (event.button === Qt.LeftButton) {
            item.activate();
            activated();
        }
    }

    WheelHandler {
        parent: root.hitArea
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.item.scroll(event.angleDelta.y || event.angleDelta.x, event.angleDelta.y === 0)
    }

    IconImage {
        anchors.centerIn: parent
        implicitSize: root.iconSize
        source: root.item.icon
    }
}

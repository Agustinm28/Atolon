import QtQuick
import qs.components
import qs.config

Item {
    id: root

    property alias value: slider.value
    property alias dimmed: slider.dimmed
    property alias wheel: slider.wheel
    property string icon: ""
    property bool expandable: false

    signal moved(real value)
    signal iconClicked
    signal expanded

    implicitHeight: 40

    Pressable {
        id: button
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        onClicked: root.iconClicked()
        Symbol { anchors.centerIn: parent; text: root.icon }
    }
    Slider {
        id: slider
        anchors.verticalCenter: parent.verticalCenter
        x: 40
        width: parent.width - x - 40
        onMoved: v => root.moved(v)
    }
    Pressable {
        visible: root.expandable
        anchors.verticalCenter: parent.verticalCenter
        x: parent.width - width
        width: 36
        height: 36
        onClicked: root.expanded()
        Symbol { anchors.centerIn: parent; text: "chevron_right" }
    }
    Label {
        visible: !root.expandable
        anchors.verticalCenter: parent.verticalCenter
        x: parent.width - width
        width: 36
        horizontalAlignment: Text.AlignHCenter
        text: Math.round(slider.shown * 100)
        color: Theme.textMuted
    }
}

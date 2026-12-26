import QtQuick
import Quickshell.Widgets
import qs.components
import qs.config

Rectangle {
    id: root

    required property var player

    implicitHeight: 64
    radius: Theme.radiusSmall
    color: Theme.surface

    component Control: Pressable {
        property string icon: ""
        width: 32
        height: 32
        opacity: enabled ? 1 : 0.4
        Symbol { anchors.centerIn: parent; text: parent.icon }
    }

    ClippingRectangle {
        id: cover
        x: 8
        y: 8
        width: 48
        height: 48
        radius: Theme.radiusSmall
        color: Theme.surfaceHover

        Symbol { anchors.centerIn: parent; visible: art.status !== Image.Ready; text: "music_note" }
        Image {
            id: art
            anchors.fill: parent
            source: root.player.trackArtUrl
            sourceSize: Qt.size(96, 96)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }
    Column {
        x: 66
        anchors.verticalCenter: parent.verticalCenter
        width: controls.x - x - 6
        spacing: 2
        Label { width: parent.width; text: root.player.trackTitle || root.player.identity; font.weight: Font.DemiBold }
        Label { width: parent.width; text: root.player.trackArtist || root.player.identity; color: Theme.textMuted }
    }
    Row {
        id: controls
        anchors.verticalCenter: parent.verticalCenter
        x: parent.width - width - 6
        Control { icon: "skip_previous"; enabled: root.player.canGoPrevious; onClicked: root.player.previous() }
        Control { icon: root.player.isPlaying ? "pause" : "play_arrow"; enabled: root.player.canTogglePlaying; onClicked: root.player.togglePlaying() }
        Control { icon: "skip_next"; enabled: root.player.canGoNext; onClicked: root.player.next() }
    }
}

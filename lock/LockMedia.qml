import QtQuick
import org.kde.plasma.private.mpris as Mpris

// Lo que está sonando, con sus controles.
Item {
    id: root

    property var look: ({})
    signal woke

    width: 320
    height: 72

    component Key: Text {
        id: key
        signal clicked
        width: 32
        height: 32
        color: "white"
        opacity: enabled ? 1 : 0.4
        font.family: "Material Symbols Rounded"
        font.pixelSize: 22
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        MouseArea { anchors.fill: parent; onClicked: { root.woke(); key.clicked(); } }
    }

    Repeater {
        model: Mpris.MultiplexerModel {}
        Rectangle {
            id: card
            required property var model
            readonly property bool shown: (model.track ?? "") !== ""
            width: root.width
            height: root.height
            visible: shown
            radius: root.look.radius ?? 20
            color: "#60000000"

            Rectangle {
                id: cover
                x: 12
                width: 48
                height: 48
                anchors.verticalCenter: parent.verticalCenter
                radius: 8
                color: "#30ffffff"
                clip: true
                Key { anchors.centerIn: parent; text: "music_note"; enabled: false }
                Image {
                    anchors.fill: parent
                    source: String(card.model.artUrl ?? "").startsWith("file:") ? card.model.artUrl : ""
                    sourceSize: Qt.size(96, 96)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            Column {
                x: 72
                width: keys.x - x - 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; color: "white"; font.family: root.look.fontFamily ?? ""; font.pixelSize: 14; font.weight: Font.DemiBold; text: card.model.track ?? "" }
                Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; color: "white"; opacity: 0.8; font.family: root.look.fontFamily ?? ""; font.pixelSize: 12; text: card.model.artist || card.model.identity || "" }
            }
            Row {
                id: keys
                x: parent.width - width - 10
                anchors.verticalCenter: parent.verticalCenter
                Key { text: "skip_previous"; enabled: card.model.canGoPrevious ?? false; onClicked: card.model.container.Previous() }
                Key { text: card.model.playbackStatus === Mpris.PlaybackStatus.Playing ? "pause" : "play_arrow"; enabled: card.model.canControl ?? false; onClicked: card.model.container.PlayPause() }
                Key { text: "skip_next"; enabled: card.model.canGoNext ?? false; onClicked: card.model.container.Next() }
            }
        }
    }
}

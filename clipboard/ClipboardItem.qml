import QtQuick
import qs.components
import qs.config

Rectangle {
    id: root

    required property int index
    required property var model
    required property var uuid

    property bool selected: false
    readonly property alias hovered: hover.hovered
    readonly property bool starred: model.starred ?? false
    readonly property size picture: model.imageSize ?? Qt.size(0, 0)
    readonly property bool isImage: picture.width > 0
    readonly property string text: {
        const raw = String(model.display ?? "");
        const urls = raw.trim().split(/\s+/);
        if (urls.every(u => u.startsWith("file://")))
            return urls.slice(0, 5).map(u => decodeURIComponent(u.split("/").pop() || u)).join("\n");
        // Un texto enorme no aporta más a la vista previa.
        return raw.slice(0, 400).trim();
    }

    signal picked
    signal removed

    height: (isImage ? preview.height : label.height) + 20
    radius: Theme.radiusSmall
    color: selected ? Theme.surfaceHover : Theme.surface

    HoverHandler { id: hover }
    MouseArea { anchors.fill: parent; onClicked: root.picked() }

    Image {
        id: preview
        visible: root.isImage
        x: 12
        y: 10
        height: visible ? Math.min(96, root.picture.height) : 0
        width: visible ? Math.min(root.width - 90, height * root.picture.width / root.picture.height) : 0
        source: visible ? root.model.decoration : ""
        sourceSize.height: 192
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        asynchronous: true
        cache: false
    }
    Label {
        id: label
        visible: !root.isImage
        x: 12
        y: 10
        width: root.width - 84
        text: root.text
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        maximumLineCount: 4
    }
    Row {
        x: parent.width - width - 6
        y: 6
        Pressable {
            width: 28
            height: 28
            visible: root.starred || root.selected
            onClicked: root.model.starred = !root.starred
            Symbol { anchors.centerIn: parent; text: "keep"; font.pixelSize: 17; color: root.starred ? Theme.accent : Theme.text }
        }
        Pressable {
            width: 28
            height: 28
            opacity: root.selected ? 1 : 0
            onClicked: root.removed()
            Symbol { anchors.centerIn: parent; text: "close"; font.pixelSize: 17 }
        }
    }
}

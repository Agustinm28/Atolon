import QtQuick
import qs.components
import qs.config
import qs.services

Item {
    id: root

    required property int folder
    required property int columns
    required property real cellWidth
    readonly property var data_: Pins.shown.find(i => i.index === folder && i.folder) ?? null

    signal back
    // Devuelve el foco al buscador.
    signal released
    signal launch(var entry)
    signal menuRequested(var entry, Item item, real x, real y)

    // La carpeta se deshizo al quedarse con una sola app.
    onData_Changed: if (!data_) Qt.callLater(back)

    Pressable {
        id: backButton
        width: 32
        height: 32
        onClicked: root.back()
        Symbol { anchors.centerIn: parent; text: "arrow_back" }
    }

    TextInput {
        id: name
        anchors.verticalCenter: backButton.verticalCenter
        x: 42
        width: parent.width - x
        height: 32
        verticalAlignment: TextInput.AlignVCenter
        text: root.data_ ? root.data_.folder.name : ""
        color: Theme.text
        selectionColor: Theme.accent
        selectByMouse: true
        clip: true
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize + 3
        font.weight: Font.DemiBold
        onEditingFinished: Pins.rename(root.folder, text)
        onAccepted: root.released()
        Keys.onEscapePressed: {
            text = root.data_ ? root.data_.folder.name : "";
            root.released();
        }
    }

    GridView {
        id: apps
        Scroller { view: apps; inset: -14 }
        anchors.fill: parent
        anchors.topMargin: 44
        clip: true
        cellWidth: root.cellWidth
        cellHeight: 92
        boundsBehavior: Flickable.StopAtBounds
        model: root.data_ ? root.data_.apps : []
        delegate: AppTile {
            id: tile
            required property var modelData
            width: root.cellWidth
            height: 92
            entry: modelData
            onClicked: event => {
                if (event.button === Qt.RightButton)
                    root.menuRequested(entry, tile, event.x, event.y);
                else
                    root.launch(entry);
            }
        }
    }
}

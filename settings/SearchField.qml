import QtQuick
import qs.components
import qs.config

// Campo para buscar, con una cruz para borrar.
Rectangle {
    id: root

    property alias text: input.text
    property string placeholder: ""

    height: 34
    radius: Theme.radiusSmall
    color: Theme.surface
    border.width: 1
    border.color: input.activeFocus ? Theme.accent : Theme.border

    // Todo el campo, menos la cruz, se usa para escribir.
    MouseArea {
        width: input.x + input.width
        height: parent.height
        cursorShape: Qt.IBeamCursor
        onPressed: input.forceActiveFocus()
    }
    Symbol { x: 9; anchors.verticalCenter: parent.verticalCenter; text: "search"; font.pixelSize: 18; color: Theme.textMuted }
    Label { x: input.x; width: input.width; anchors.verticalCenter: parent.verticalCenter; visible: input.text === ""; text: root.placeholder; color: Theme.textMuted }
    TextInput {
        id: input
        x: 35
        width: parent.width - x - (erase.visible ? 34 : 10)
        height: parent.height
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        selectByMouse: true
        color: Theme.text
        selectionColor: Theme.accent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        HoverHandler { cursorShape: Qt.IBeamCursor }
        Keys.onEscapePressed: event => {
            event.accepted = text !== "";
            text = "";
        }
    }
    Pressable {
        id: erase
        visible: input.text !== ""
        x: parent.width - width - 4
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 26
        onClicked: {
            input.text = "";
            input.forceActiveFocus();
        }
        Symbol { anchors.centerIn: parent; text: "close"; font.pixelSize: 16; color: Theme.textMuted }
    }
}

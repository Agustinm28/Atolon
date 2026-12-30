import QtQuick
import qs.components
import qs.config

Option {
    id: root

    property string value: ""
    property string placeholder: ""
    property int fieldWidth: 180
    // Devuelve si el texto se puede guardar.
    property var accepts: text => true
    // Avisa con cada tecla, aunque no sea válido: decide quien lo usa.
    property bool live: false
    signal edited(string value)

    Rectangle {
        width: root.fieldWidth
        height: 34
        radius: Theme.radiusSmall
        color: Theme.surface
        border.width: 1
        border.color: !root.accepts(input.text) ? Theme.attention : input.activeFocus ? Theme.accent : Theme.border

        Label { x: 10; anchors.verticalCenter: parent.verticalCenter; visible: input.text === ""; text: root.placeholder; color: Theme.textMuted }
        TextInput {
            id: input
            x: 10
            width: parent.width - 20
            height: parent.height
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            selectByMouse: true
            text: root.value
            color: Theme.text
            selectionColor: Theme.accent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            HoverHandler { cursorShape: Qt.IBeamCursor }
            onTextEdited: if (root.live) root.edited(text)
            onEditingFinished: {
                if (!root.live && text !== root.value && root.accepts(text))
                    root.edited(text);
                // Escribir rompe el enlace con el valor guardado.
                text = Qt.binding(() => root.value);
            }
        }
    }
}

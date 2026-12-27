import QtQuick
import qs.config

// Botón que pide un segundo clic antes de una acción que no se deshace.
ActionButton {
    id: root

    property string label: ""
    property string question: I18n.tr("¿Seguro?")
    property bool armed: false
    signal confirmed

    text: armed ? question : label
    onClicked: {
        if (armed)
            confirmed();
        armed = !armed;
    }
    Timer { running: root.armed; interval: 4000; onTriggered: root.armed = false }
}

import QtQuick
import qs.components
import qs.config
import qs.platform.kde

// Cambios de pantalla pendientes de aplicar o de confirmar.
Item {
    id: root

    readonly property bool shown: Displays.dirty || Displays.confirming || Displays.error !== ""
    implicitHeight: shown ? 64 : 0
    visible: shown

    Rectangle { width: parent.width; height: 1; color: Theme.border }
    Label {
        x: 28
        width: actions.x - x - 16
        anchors.verticalCenter: parent.verticalCenter
        wrapMode: Text.Wrap
        maximumLineCount: 2
        color: Displays.error && !Displays.confirming ? Theme.attention : Theme.text
        text: Displays.confirming ? (Displays.error ? Displays.error + ". " : "") + "¿Conservar los cambios? Se deshacen en " + Displays.seconds + " s"
            : Displays.error ? "No se pudo completar: " + Displays.error
            : "Hay cambios sin aplicar"
    }
    Row {
        id: actions
        x: parent.width - width - 28
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        enabled: !Displays.busy

        ActionButton {
            text: Displays.confirming ? "Deshacer" : Displays.dirty ? "Descartar" : "Cerrar"
            onClicked: Displays.confirming ? Displays.revert() : Displays.discard()
        }
        ActionButton {
            visible: Displays.confirming || Displays.dirty
            text: Displays.confirming ? "Conservar" : "Aplicar"
            onClicked: Displays.confirming ? Displays.keep() : Displays.apply()
        }
    }
}

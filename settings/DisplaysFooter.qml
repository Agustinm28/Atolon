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
        text: Displays.confirming ? (Displays.error ? Displays.error + ". " : "") + I18n.tr("¿Conservar los cambios? Se deshacen en ") + Displays.seconds + " s"
            : Displays.error ? I18n.tr("No se pudo completar: ") + Displays.error
            : I18n.tr("Hay cambios sin aplicar")
    }
    Row {
        id: actions
        x: parent.width - width - 28
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        enabled: !Displays.busy

        ActionButton {
            text: Displays.confirming ? I18n.tr("Deshacer") : Displays.dirty ? I18n.tr("Descartar") : I18n.tr("Cerrar")
            onClicked: Displays.confirming ? Displays.revert() : Displays.discard()
        }
        ActionButton {
            visible: Displays.confirming || Displays.dirty
            text: Displays.confirming ? I18n.tr("Conservar") : I18n.tr("Aplicar")
            onClicked: Displays.confirming ? Displays.keep() : Displays.apply()
        }
    }
}

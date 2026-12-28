import QtQuick
import qs.components
import qs.config
import qs.platform.kde

Column {
    id: root

    property bool confirming: false

    width: parent ? parent.width : 0
    spacing: 20

    Group {
        title: I18n.tr("Barra del escritorio")
        Option {
            title: Session.replaced ? I18n.tr("Atolon reemplaza al panel de Plasma") : I18n.tr("Se usa el panel de Plasma")
            note: Session.busy ? I18n.tr("Aplicando los cambios…")
                : root.confirming && Session.replaced ? I18n.tr("Vuelven los paneles de Plasma como estaban, y Atolon se cierra y deja de iniciar con la sesión.")
                : root.confirming ? I18n.tr("Se guardan y quitan los paneles de Plasma. El fondo parpadea unos segundos; tus ventanas siguen abiertas.")
                : Session.replaced ? I18n.tr("Los paneles de Plasma están guardados y se pueden recuperar.")
                : I18n.tr("Quita los paneles de Plasma, inicia Atolon con la sesión y le pasa las teclas Meta, Meta+V y Meta+Z, las notificaciones y el portapapeles.")
            Row {
                spacing: 8
                Pressable {
                    visible: root.confirming && !Session.busy
                    width: 90
                    height: 34
                    onClicked: root.confirming = false
                    Label { anchors.centerIn: parent; text: I18n.tr("Cancelar") }
                }
                Pressable {
                    width: 150
                    height: 34
                    filled: true
                    enabled: !Session.busy
                    opacity: enabled ? 1 : 0.5
                    onClicked: {
                        if (root.confirming)
                            Session.run([Session.replaced ? "restore" : "replace"]);
                        root.confirming = !root.confirming;
                    }
                    Label { anchors.centerIn: parent; text: root.confirming ? I18n.tr("Continuar") : Session.replaced ? I18n.tr("Volver a Plasma") : I18n.tr("Usar Atolon") }
                }
            }
        }
        Label {
            visible: Session.error !== "" && !Session.busy
            x: 16
            width: parent.width - 32
            bottomPadding: 12
            text: I18n.tr("No se pudo completar: ") + I18n.error(Session.error)
            color: Theme.attention
            wrapMode: Text.Wrap
            maximumLineCount: 4
        }
    }

    Group {
        title: I18n.tr("Sesión")
        enabled: !Session.busy
        SwitchOption {
            title: I18n.tr("Iniciar con la sesión")
            note: Session.replaced && !Session.autostart ? I18n.tr("Sin esto, al entrar no vas a tener ninguna barra.") : I18n.tr("Si se cierra por un error, vuelve a abrirse sola")
            checked: Session.autostart
            onToggled: v => Session.run(["autostart", v ? "on" : "off"])
        }
        SwitchOption {
            title: I18n.tr("Usar las teclas Meta y Meta+V")
            note: I18n.tr("Abren el menú y el portapapeles. Al apagarlo, vuelven a lo que tenían asignado")
            checked: Session.meta
            onToggled: v => Session.run(["meta", v ? "on" : "off"])
        }
    }
}

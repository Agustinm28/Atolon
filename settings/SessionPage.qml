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
        title: "Barra del escritorio"
        Option {
            title: Session.replaced ? "Atolon reemplaza al panel de Plasma" : "Se usa el panel de Plasma"
            note: Session.busy ? "Aplicando los cambios…"
                : root.confirming && Session.replaced ? "Vuelven los paneles de Plasma como estaban, y Atolon se cierra y deja de iniciar con la sesión."
                : root.confirming ? "Se guardan y quitan los paneles de Plasma. El fondo parpadea unos segundos; tus ventanas siguen abiertas."
                : Session.replaced ? "Los paneles de Plasma están guardados y se pueden recuperar."
                : "Quita los paneles de Plasma, inicia Atolon con la sesión y le pasa las teclas Meta y Meta+V, las notificaciones y el portapapeles."
            Row {
                spacing: 8
                Pressable {
                    visible: root.confirming && !Session.busy
                    width: 90
                    height: 34
                    onClicked: root.confirming = false
                    Label { anchors.centerIn: parent; text: "Cancelar" }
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
                    Label { anchors.centerIn: parent; text: root.confirming ? "Continuar" : Session.replaced ? "Volver a Plasma" : "Usar Atolon" }
                }
            }
        }
        Label {
            visible: Session.error !== "" && !Session.busy
            x: 16
            width: parent.width - 32
            bottomPadding: 12
            text: "No se pudo completar: " + Session.error
            color: Theme.attention
            wrapMode: Text.Wrap
            maximumLineCount: 4
        }
    }

    Group {
        title: "Sesión"
        enabled: !Session.busy
        SwitchOption {
            title: "Iniciar con la sesión"
            note: Session.replaced && !Session.autostart ? "Sin esto, al entrar no vas a tener ninguna barra." : "Si se cierra por un error, vuelve a abrirse sola"
            checked: Session.autostart
            onToggled: v => Session.run(["autostart", v ? "on" : "off"])
        }
        SwitchOption {
            title: "Usar las teclas Meta y Meta+V"
            note: "Abren el menú y el portapapeles. Al apagarlo, vuelven a lo que tenían asignado"
            checked: Session.meta
            onToggled: v => Session.run(["meta", v ? "on" : "off"])
        }
    }
}

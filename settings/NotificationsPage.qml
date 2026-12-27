import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.platform.kde

Column {
    id: root

    property bool confirming: false
    property bool failed: false
    readonly property bool enabled_: Config.notifications.enabled

    width: parent ? parent.width : 0
    spacing: 20

    // La barra hace el cambio: es la que recibe las notificaciones.
    Process {
        id: request
        command: ["qs", "ipc", "-p", Quickshell.shellDir, "call", "atolon", "notifications", root.enabled_ ? "false" : "true"]
        onExited: code => root.failed = code !== 0
    }

    Group {
        Option {
            title: root.enabled_ ? I18n.tr("Las recibe Atolon") : I18n.tr("Las recibe Plasma")
            note: root.failed ? I18n.tr("No se pudo cambiar: la barra de Atolon no está abierta.")
                : root.confirming ? I18n.tr("El fondo y los paneles de Plasma van a parpadear unos segundos.") + (root.enabled_ ? I18n.tr(" También se reinicia la barra.") : "") + I18n.tr(" Tus ventanas siguen abiertas.")
                : Session.replaced ? I18n.tr("Plasma solo puede recibirlas con su panel, que está reemplazado.")
                : root.enabled_ ? I18n.tr("Avisos e historial con el estilo de Atolon.") : I18n.tr("Atolon puede reemplazarlas, con avisos e historial propios.")
            Row {
                spacing: 8
                Pressable {
                    visible: root.confirming
                    width: 90
                    height: 34
                    onClicked: root.confirming = false
                    Label { anchors.centerIn: parent; text: I18n.tr("Cancelar") }
                }
                Pressable {
                    visible: !Session.replaced || !root.enabled_
                    width: 150
                    height: 34
                    filled: true
                    onClicked: {
                        root.failed = false;
                        if (root.confirming)
                            request.running = true;
                        root.confirming = !root.confirming;
                    }
                    Label { anchors.centerIn: parent; text: root.confirming ? I18n.tr("Continuar") : root.enabled_ ? I18n.tr("Volver a Plasma") : I18n.tr("Usar Atolon") }
                }
            }
        }
    }

    Group {
        title: I18n.tr("Avisos en pantalla")
        opacity: root.enabled_ ? 1 : 0.5
        enabled: root.enabled_
        Option {
            title: I18n.tr("Esquina")
            Choice {
                options: [{ value: "top-left", icon: "north_west" }, { value: "top-right", icon: "north_east" }, { value: "bottom-left", icon: "south_west" }, { value: "bottom-right", icon: "south_east" }]
                current: Config.notifications.position
                onPicked: v => Config.notifications.position = v
            }
        }
        SwitchOption {
            title: I18n.tr("Progreso de copias y descargas")
            note: Session.replaced ? I18n.tr("Con botones para pausar y cancelar") : I18n.tr("Mientras uses su panel, lo muestra Plasma")
            checked: Config.notifications.jobs
            onToggled: v => Config.notifications.jobs = v
        }
        NumberOption {
            title: I18n.tr("Tiempo en pantalla")
            note: I18n.tr("Cuando la app no indica otro")
            from: 2; to: 20; unit: " s"
            value: Config.notifications.timeout
            onChanged: v => Config.notifications.timeout = v
        }
        NumberOption {
            title: I18n.tr("Avisos a la vez")
            from: 1; to: 8
            value: Config.notifications.maxPopups
            onChanged: v => Config.notifications.maxPopups = v
        }
        NumberOption {
            title: I18n.tr("Tamaño del historial")
            from: 10; to: 200; step: 10
            value: Config.notifications.history
            onChanged: v => Config.notifications.history = v
        }
    }
}

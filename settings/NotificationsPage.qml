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
            title: root.enabled_ ? "Las recibe Atolon" : "Las recibe Plasma"
            note: root.failed ? "No se pudo cambiar: la barra de Atolon no está abierta."
                : root.confirming ? "El fondo y los paneles de Plasma van a parpadear unos segundos." + (root.enabled_ ? " También se reinicia la barra." : "") + " Tus ventanas siguen abiertas."
                : Session.replaced ? "Plasma solo puede recibirlas con su panel, que está reemplazado."
                : root.enabled_ ? "Avisos e historial con el estilo de Atolon." : "Atolon puede reemplazarlas, con avisos e historial propios."
            Row {
                spacing: 8
                Pressable {
                    visible: root.confirming
                    width: 90
                    height: 34
                    onClicked: root.confirming = false
                    Label { anchors.centerIn: parent; text: "Cancelar" }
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
                    Label { anchors.centerIn: parent; text: root.confirming ? "Continuar" : root.enabled_ ? "Volver a Plasma" : "Usar Atolon" }
                }
            }
        }
    }

    Group {
        title: "Avisos en pantalla"
        opacity: root.enabled_ ? 1 : 0.5
        enabled: root.enabled_
        Option {
            title: "Esquina"
            Choice {
                options: [{ value: "top-left", icon: "north_west" }, { value: "top-right", icon: "north_east" }, { value: "bottom-left", icon: "south_west" }, { value: "bottom-right", icon: "south_east" }]
                current: Config.notifications.position
                onPicked: v => Config.notifications.position = v
            }
        }
        SwitchOption {
            title: "Progreso de copias y descargas"
            note: Session.replaced ? "Con botones para pausar y cancelar" : "Mientras uses su panel, lo muestra Plasma"
            checked: Config.notifications.jobs
            onToggled: v => Config.notifications.jobs = v
        }
        NumberOption {
            title: "Tiempo en pantalla"
            note: "Cuando la app no indica otro"
            from: 2; to: 20; unit: " s"
            value: Config.notifications.timeout
            onChanged: v => Config.notifications.timeout = v
        }
        NumberOption {
            title: "Avisos a la vez"
            from: 1; to: 8
            value: Config.notifications.maxPopups
            onChanged: v => Config.notifications.maxPopups = v
        }
        NumberOption {
            title: "Tamaño del historial"
            from: 10; to: 200; step: 10
            value: Config.notifications.history
            onChanged: v => Config.notifications.history = v
        }
    }
}

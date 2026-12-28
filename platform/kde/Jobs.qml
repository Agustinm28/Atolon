pragma Singleton
import QtQuick
import Quickshell
import org.kde.notificationmanager as Kde
import qs.config

// Copias, descargas y otras tareas que las apps de KDE informan a Plasma.
Singleton {
    id: root

    // El módulo de KDE ocupa la misma ruta de D-Bus que las notificaciones de
    // Atolon: tiene que cargarse después. Lo indica el servicio de notificaciones.
    property bool ready: false
    readonly property bool available: ready && Session.replaced && Config.notifications.jobs
    property var all: []
    readonly property var popups: all.filter(job => !job.hidden)
    readonly property int active: all.filter(job => job.running || job.paused).length

    LazyLoader {
        active: root.available

        Scope {
            Kde.Notifications {
                id: source
                showNotifications: false
                showJobs: true
                showExpired: true
                showDismissed: true
                groupMode: Kde.Notifications.GroupDisabled
            }
            Instantiator {
                model: source
                onObjectAdded: (index, job) => root.all = [job].concat(root.all)
                onObjectRemoved: (index, job) => root.all = root.all.filter(j => j !== job)

                QtObject {
                    id: job
                    required property var model
                    required property int index

                    readonly property string app: model.applicationName ?? ""
                    readonly property string entry: model.desktopEntry ?? ""
                    readonly property string icon: model.applicationIconName || "folder-download"
                    readonly property string title: model.summary ?? ""
                    readonly property var details: model.jobDetails ?? null
                    readonly property int percentage: model.percentage ?? 0
                    readonly property bool running: model.jobState === Kde.Notifications.JobStateRunning
                    readonly property bool paused: model.jobState === Kde.Notifications.JobStateSuspended
                    readonly property bool finished: !running && !paused
                    // 1 es una cancelación del usuario.
                    readonly property bool failed: finished && (model.jobError ?? 0) > 1
                    readonly property string message: details?.errorText || details?.text || ""
                    readonly property bool pausable: model.suspendable ?? false
                    readonly property bool cancelable: model.killable ?? false
                    readonly property url destination: details?.effectiveDestUrl ?? ""
                    // Fuera de la pantalla, pero todavía en el panel del reloj.
                    property bool hidden: false

                    function pause(): void { source.suspendJob(source.index(index, 0)); }
                    function resume(): void { source.resumeJob(source.index(index, 0)); }
                    function cancel(): void { source.killJob(source.index(index, 0)); }
                    function close(): void { source.close(source.index(index, 0)); }

                    // Una falla queda a la vista hasta que se la cierre.
                    onFailedChanged: if (failed) hidden = false
                    readonly property Timer done: Timer {
                        running: job.finished && !job.failed
                        interval: job.model.jobError ? 300 : Config.notifications.timeout * 1000
                        onTriggered: job.close()
                    }
                }
            }
        }
    }
}

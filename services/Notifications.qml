pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.config
import qs.platform.kde

// Servidor de notificaciones, avisos en pantalla e historial.
Singleton {
    id: root

    readonly property bool enabled: Config.notifications.enabled
    // Más recientes primero.
    readonly property var all: loader.item ? Array.from(loader.item.trackedNotifications.values).reverse() : []
    readonly property var popups: all.filter(n => popupIds.includes(n.id)).slice(0, Math.max(1, Config.notifications.maxPopups))

    property var popupIds: []
    // Hora de llegada por id.
    property var times: ({})
    property int unread: 0
    // Con el historial a la vista, los avisos van directo ahí.
    property bool panelOpen: false
    onPanelOpenChanged: {
        for (const n of Array.from(popups))
            hide(n);
        popupIds = [];
        unread = 0;
    }
    // Monitor donde se muestran los avisos.
    property string screen: ""

    function receive(n: var): void {
        n.tracked = true;
        times[n.id] = new Date();
        const critical = n.urgency === NotificationUrgency.Critical;
        // Las que sobreviven a una recarga ya se mostraron.
        if (!n.lastGeneration) {
            if (!n.transient && !panelOpen)
                unread++;
            if (!panelOpen && (critical || !System.dnd)) {
                if (popupIds.length === 0)
                    Desktop.withActiveOutput(name => root.screen = name);
                popupIds = popupIds.concat([n.id]);
            } else if (n.transient) {
                n.expire();
                return;
            }
        } else if (n.transient) {
            n.expire();
            return;
        }
        const old = all.slice(Math.max(1, Config.notifications.history));
        for (const extra of old)
            extra.dismiss();
    }
    // Quita el aviso de la pantalla y lo deja en el historial.
    function hide(n: var): void {
        popupIds = popupIds.filter(id => id !== n.id);
        if (n.transient)
            n.expire();
    }
    function clear(): void {
        for (const n of Array.from(all))
            n.dismiss();
        popupIds = [];
        unread = 0;
    }
    function activate(n: var): void {
        const action = Array.from(n.actions).find(a => a.identifier === "default");
        popupIds = popupIds.filter(id => id !== n.id);
        if (action)
            action.invoke();
        else
            n.dismiss();
    }

    Timer {
        running: !root.enabled || loader.item !== null
        interval: 1000
        onTriggered: Jobs.ready = true
    }
    LazyLoader {
        id: loader
        active: root.enabled

        NotificationServer {
            keepOnReload: true
            persistenceSupported: true
            bodySupported: true
            bodyMarkupSupported: true
            bodyHyperlinksSupported: true
            actionsSupported: true
            imageSupported: true
            onNotification: n => root.receive(n)
        }
    }
}

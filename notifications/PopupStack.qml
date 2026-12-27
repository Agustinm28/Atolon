import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs.config
import qs.platform.kde
import qs.services

// Avisos en pantalla. La ventana tiene tamaño fijo y solo recibe el puntero
// sobre los avisos; existe únicamente mientras hay alguno.
LazyLoader {
    id: root

    // Mantiene la ventana hasta que termina la animación de salida.
    property bool lingering: false
    readonly property bool any: Notifications.popups.length > 0 || jobs.length > 0
    readonly property var jobs: System.dnd || Notifications.panelOpen ? [] : Jobs.popups
    onAnyChanged: {
        if (any)
            lingering = true;
        else
            linger.start();
    }
    readonly property var _timer: Timer {
        id: linger
        interval: Theme.animation + 50
        onTriggered: root.lingering = root.any
    }

    active: lingering

    PanelWindow {
        id: window

        readonly property string place: Config.notifications.position
        readonly property bool onTop: place.startsWith("top")
        readonly property bool onLeft: place.endsWith("left")
        // Deja lugar para la barra si comparte el borde.
        readonly property int barSpace: Config.bar.thickness + (Config.bar.mode === "full" ? 0 : Config.bar.margin)
        function gap(edge: string): int {
            return 12 + (Config.bar.position === edge ? barSpace : 0);
        }

        screen: Quickshell.screens.find(s => s.name === Notifications.screen) ?? Quickshell.screens[0]
        color: "transparent"
        implicitWidth: 372
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: onLeft; right: !onLeft }
        margins {
            top: gap("top")
            bottom: gap("bottom")
            left: onLeft ? gap("left") : 0
            right: onLeft ? 0 : gap("right")
        }
        WlrLayershell.namespace: "atolon-notifications"
        // Solo las urgentes se muestran sobre las ventanas a pantalla completa.
        WlrLayershell.layer: Notifications.popups.some(n => n.urgency === NotificationUrgency.Critical) ? WlrLayer.Overlay : WlrLayer.Top

        readonly property var current: Notifications.popups.map(n => n.id)
        // Los avisos a la vista más los que se están yendo, de más nuevo a más viejo.
        property var ids: []
        function merge(): void {
            ids = Array.from(new Set(current.concat(ids))).sort((a, b) => b - a);
        }
        onCurrentChanged: merge()
        Component.onCompleted: merge()

        readonly property int spacing: 8
        readonly property real jobsSpace: jobList.height > 0 ? jobList.height + spacing : 0
        // Espacio que ocupan los primeros `count` avisos, con su alto de este momento.
        function space(count: int): real {
            let total = jobsSpace;
            for (let i = 0; i < Math.min(count, cards.count); i++) {
                const slot = cards.itemAt(i);
                if (slot && !slot.leaving)
                    total += slot.height + spacing;
            }
            return total;
        }

        mask: Region {
            y: window.onTop ? 0 : window.height - height
            width: window.width
            height: Math.min(window.height, Math.ceil(window.space(cards.count)))
        }

        Item {
            id: area
            anchors.fill: parent

            // Con el puntero encima se detiene la cuenta de todos los avisos.
            HoverHandler { id: hover }

            // Las copias quedan junto al borde, antes que los avisos.
            Column {
                id: jobList
                y: window.onTop ? 0 : parent.height - height
                width: parent.width
                spacing: window.spacing
                Repeater {
                    model: ScriptModel { values: root.jobs }
                    JobCard {
                        required property var modelData
                        job: modelData
                        width: jobList.width
                    }
                }
            }

            // Cada posición sale siempre del alto real de los avisos anteriores: si
            // uno crece o llegan varios juntos, los demás se acomodan sin encimarse.
            Repeater {
                id: cards
                model: ScriptModel { values: window.ids }

                NotificationCard {
                    id: card
                    required property int modelData
                    required property int index
                    readonly property bool leaving: !window.current.includes(modelData)
                    readonly property real offset: window.space(index)
                    property bool placed: false

                    notification: Notifications.popups.find(n => n.id === modelData) ?? null
                    enabled: !leaving
                    width: area.width
                    height: implicitHeight
                    y: window.onTop ? offset : area.height - offset - height
                    // Los nuevos entran por encima de los que se corren.
                    z: -index
                    onClosed: notification.dismiss()
                    onActivated: Notifications.activate(notification)

                    Component.onCompleted: Qt.callLater(() => placed = true)
                    Behavior on y {
                        enabled: card.placed && !card.leaving
                        NumberAnimation { duration: Theme.animation; easing.type: Easing.OutCubic }
                    }

                    NumberAnimation on x { from: window.onLeft ? -60 : 60; to: 0; duration: Theme.animation; easing.type: Easing.OutCubic }
                    opacity: placed && !leaving ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.animation } }

                    Timer {
                        interval: Theme.animation + 20
                        running: card.leaving
                        onTriggered: window.ids = window.ids.filter(id => id !== card.modelData)
                    }
                    Timer {
                        // En milisegundos; la app puede no indicarlo.
                        readonly property real asked: card.info.timeout
                        interval: Math.max(1000, asked > 0 ? asked : Config.notifications.timeout * 1000)
                        running: !card.leaving && !hover.hovered && !(card.info.critical && asked <= 0)
                        onTriggered: Notifications.hide(card.notification)
                    }
                }
            }
        }
    }
}

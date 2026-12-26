import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs.config
import qs.services

// Avisos en pantalla. La ventana tiene tamaño fijo y solo recibe el puntero
// sobre los avisos; existe únicamente mientras hay alguno.
LazyLoader {
    id: root

    // Mantiene la ventana hasta que termina la animación de salida.
    property bool lingering: false
    readonly property bool any: Notifications.popups.length > 0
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

        mask: Region {
            y: window.onTop ? 0 : window.height - height
            width: window.width
            height: Math.min(window.height, Math.ceil(list.contentHeight))
        }

        Item {
            anchors.fill: parent

            // Con el puntero encima se detiene la cuenta de todos los avisos.
            HoverHandler { id: hover }

            ListView {
                id: list
                anchors.fill: parent
                verticalLayoutDirection: window.onTop ? ListView.TopToBottom : ListView.BottomToTop
                interactive: false
                spacing: 8
                model: ScriptModel { values: Notifications.popups }

                add: Transition {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.animation }
                    NumberAnimation { property: "x"; from: window.onLeft ? -60 : 60; to: 0; duration: Theme.animation; easing.type: Easing.OutCubic }
                }
                remove: Transition {
                    NumberAnimation { property: "opacity"; to: 0; duration: Theme.animation }
                }
                displaced: Transition {
                    NumberAnimation { property: "y"; duration: Theme.animation; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "opacity"; to: 1; duration: Theme.animation }
                    NumberAnimation { property: "x"; to: 0; duration: Theme.animation }
                }

                delegate: NotificationCard {
                    id: card
                    required property var modelData
                    notification: modelData
                    width: list.width
                    onClosed: notification.dismiss()
                    onActivated: Notifications.activate(notification)

                    Timer {
                        // En milisegundos; la app puede no indicarlo.
                        readonly property real asked: card.info.timeout
                        interval: Math.max(1000, asked > 0 ? asked : Config.notifications.timeout * 1000)
                        running: !hover.hovered && !(card.info.critical && asked <= 0)
                        onTriggered: Notifications.hide(card.notification)
                    }
                }
            }
        }
    }
}

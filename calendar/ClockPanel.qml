import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.notifications
import qs.platform.kde
import qs.services

// Panel del reloj: historial de notificaciones y calendario.
Column {
    id: root

    required property date now
    property real maxHeight: 640

    signal done

    function when(n: var): string {
        const at = Notifications.times[n.id];
        if (!at)
            return "";
        const minutes = Math.floor((now.getTime() - at.getTime()) / 60000);
        return minutes < 1 ? I18n.tr("ahora") : minutes < 60 ? I18n.tr("hace %1 min").arg(minutes)
            : at.toDateString() === now.toDateString() ? Qt.formatTime(at, "HH:mm") : Qt.formatDateTime(at, "dd/MM HH:mm");
    }

    width: 348
    spacing: 6

    Column {
        visible: Notifications.enabled
        width: parent.width
        spacing: 6

        Item {
            width: parent.width
            height: 32

            Label {
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                text: I18n.tr("Notificaciones")
                font.weight: Font.DemiBold
                font.pixelSize: Theme.fontSize + 1
            }
            Row {
                x: parent.width - width
                spacing: 2
                Pressable {
                    width: 32
                    height: 32
                    highlighted: System.dnd
                    onClicked: System.setDnd(!System.dnd)
                    Symbol { anchors.centerIn: parent; text: System.dnd ? "notifications_off" : "notifications"; color: System.dnd ? Theme.accent : Theme.text }
                }
                Pressable {
                    visible: Notifications.all.length > 0
                    width: 32
                    height: 32
                    onClicked: Notifications.clear()
                    Symbol { anchors.centerIn: parent; text: "clear_all" }
                }
            }
        }
        Repeater {
            model: ScriptModel { values: Jobs.all }
            JobCard {
                required property var modelData
                job: modelData
                hideable: false
                width: parent.width
                color: Theme.surface
                radius: Theme.radiusSmall
            }
        }
        Label {
            visible: Notifications.all.length === 0 && Jobs.all.length === 0
            width: parent.width
            height: visible ? 56 : 0
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: I18n.tr("No hay notificaciones")
            color: Theme.textMuted
        }
        ListView {
            id: history
            // Dentro de la lista: su contenedor es una columna que la acomodaría.
            Scroller { view: history; host: history }
            visible: count > 0
            width: parent.width
            height: visible ? Math.min(contentHeight, Math.max(80, root.maxHeight - calendar.height - 32 - 24 - 48 - Jobs.all.length * 98)) : 0
            clip: true
            spacing: 6
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: Notifications.all }
            delegate: NotificationCard {
                required property var modelData
                notification: modelData
                when: root.when(modelData)
                width: ListView.view.width
                color: Theme.surface
                radius: Theme.radiusSmall
                onClosed: notification.dismiss()
                onActivated: {
                    Notifications.activate(notification);
                    root.done();
                }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.border }
    }

    Label {
        x: 10
        height: 30
        verticalAlignment: Text.AlignVCenter
        text: {
            const s = root.now.toLocaleDateString(I18n.locale, I18n.tr("dddd d 'de' MMMM"));
            return s[0].toUpperCase() + s.slice(1);
        }
        color: Theme.textMuted
    }
    Calendar {
        id: calendar
        width: parent.width
        today: root.now
    }
}

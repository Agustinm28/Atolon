import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.notifications
import qs.platform.kde
import qs.services

// Lo que abre el reloj: el calendario y el historial de notificaciones, en dos
// paneles sueltos, uno al lado del otro o uno sobre el otro. También pueden ir unidos,
// con una línea en el medio: ahí el fondo lo dibuja BarPopup.
Item {
    id: root

    required property date now
    property real maxHeight: 640
    property bool beside: false
    property bool joined: false
    readonly property int column: 348
    readonly property int gap: !joined ? 8 : beside ? 25 : 13
    readonly property real pad: joined ? 0 : Theme.padding
    readonly property var cards: [monthCard, noticesCard]

    signal done

    function when(n: var): string {
        const at = Notifications.times[n.id];
        if (!at)
            return "";
        const minutes = Math.floor((now.getTime() - at.getTime()) / 60000);
        return minutes < 1 ? I18n.tr("ahora") : minutes < 60 ? I18n.tr("hace %1 min").arg(minutes)
            : at.toDateString() === now.toDateString() ? Qt.formatTime(at, "HH:mm") : Qt.formatDateTime(at, "dd/MM HH:mm");
    }

    // Lado a lado, los dos miden lo mismo.
    readonly property real tall: Math.max(month.height, notices.height) + pad * 2

    width: beside ? noticesCard.x + noticesCard.width : monthCard.width
    height: monthCard.y + monthCard.height

    Rectangle {
        visible: root.joined && noticesCard.visible
        x: root.beside ? monthCard.width + 12 : 0
        y: root.beside ? 0 : noticesCard.height + 6
        width: root.beside ? 1 : root.width
        height: root.beside ? root.height : 1
        color: Theme.border
    }

    Surface {
        id: monthCard
        color: root.joined ? "transparent" : Theme.popup
        border.width: root.joined ? 0 : Theme.borderWidth
        y: root.beside || !noticesCard.visible ? 0 : noticesCard.height + root.gap
        width: root.column + root.pad * 2
        height: root.beside ? root.tall : month.height + root.pad * 2

        Column {
            id: month
            x: root.pad
            y: root.pad
            width: root.column
            spacing: 6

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
    }

    Surface {
        id: noticesCard
        color: root.joined ? "transparent" : Theme.popup
        border.width: root.joined ? 0 : Theme.borderWidth
        visible: Notifications.enabled
        x: root.beside ? monthCard.width + root.gap : 0
        width: monthCard.width
        height: root.beside ? root.tall : notices.height + root.pad * 2

        Column {
            id: notices
            x: root.pad
            y: root.pad
            width: root.column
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
                height: !visible ? 0 : root.beside ? month.height - 38 : 56
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: I18n.tr("No hay notificaciones")
                color: Theme.textMuted
            }
            ListView {
                id: history
                // Dentro de la lista: su contenedor es una columna que la acomodaría.
                Scroller { id: scroller; view: history; host: history }
                visible: count > 0
                width: parent.width
                height: visible ? Math.min(contentHeight, Math.max(80, (root.beside ? month.height - 38 : root.maxHeight - monthCard.height - root.gap - root.pad * 2 - 38) - Jobs.all.length * 98)) : 0
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: Notifications.all }
                delegate: NotificationCard {
                    required property var modelData
                    notification: modelData
                    when: root.when(modelData)
                    width: ListView.view.width - (scroller.needed ? 12 : 0)
                    color: Theme.surface
                    radius: Theme.radiusSmall
                    onClosed: notification.dismiss()
                    onActivated: {
                        Notifications.activate(notification);
                        root.done();
                    }
                }
            }
        }
    }
}

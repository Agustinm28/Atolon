import QtQuick
import Quickshell
import qs.calendar
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Hora y fecha. El clic abre el calendario y las notificaciones.
Pressable {
    id: root

    required property var bar

    implicitWidth: bar.vertical ? bar.cell : 4 * Math.ceil((row.implicitWidth + 16) / 4)
    implicitHeight: bar.vertical ? row.implicitHeight + 12 : bar.cell
    highlighted: popup.open
    onClicked: popup.toggle()

    SystemClock {
        id: clock
        precision: Config.clock.time.includes("s") ? SystemClock.Seconds : SystemClock.Minutes
    }

    Grid {
        id: row
        anchors.centerIn: parent
        // Con columnas de más, Grid suma una separación al final.
        rows: root.bar.vertical ? -1 : 1
        columns: root.bar.vertical ? 1 : -1
        spacing: root.bar.vertical ? 6 : 10
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        Column {
            id: column

            Label {
                font.pixelSize: BarMetrics.text
                x: root.bar.vertical ? (column.width - width) / 2 : column.width - width
                text: clock.date.toLocaleString(I18n.locale, root.bar.vertical ? "HH\nmm" : Config.clock.time)
            }
            Label {
                font.pixelSize: BarMetrics.text
                x: root.bar.vertical ? (column.width - width) / 2 : column.width - width
                text: clock.date.toLocaleString(I18n.locale, root.bar.vertical ? "dd/MM" : Config.clock.date)
                color: root.bar.vertical ? Theme.textMuted : Theme.text
            }
        }

        Symbol {
            visible: Notifications.enabled
            text: Jobs.active > 0 ? "downloading" : System.dnd ? "notifications_paused" : Notifications.unread > 0 ? "notifications_unread" : "notifications"
            font.pixelSize: BarMetrics.glyph
            color: Notifications.unread > 0 && !System.dnd ? Theme.accent : Theme.text
        }
    }

    BarPopup {
        id: popup
        // Los dos paneles de ClockPanel lado a lado, si entran en la pantalla. Unidos,
        // comparten el fondo y los separa una línea.
        readonly property bool joined: Config.notifications.panelStyle === "joined"
        readonly property real card: 348 + Theme.padding * 2
        readonly property real wide: joined ? card + 348 + 25 : card * 2 + 8
        inset: beside ? 8 : 0
        readonly property bool beside: Notifications.enabled && Config.notifications.panel !== "top"
            && wide + 16 <= root.bar.screen.width - (root.bar.vertical ? root.bar.strip : 0) - 24
        bar: root.bar
        target: root
        grabFocus: true
        canvas: Qt.size(beside ? wide + inset * 2 : card, Math.min(720, root.bar.screen.height - root.bar.strip - 24))
        onOpenChanged: Notifications.panelOpen = open

        cards: joined ? null : panels.item?.cards ?? []

        Loader {
            id: panels
            active: popup.open
            sourceComponent: ClockPanel {
                now: clock.date
                beside: popup.beside
                joined: popup.joined
                maxHeight: popup.canvas.height - (joined ? Theme.padding * 2 : 0)
                onDone: popup.open = false
            }
        }
    }
}

import QtQuick
import Quickshell
import qs.components
import qs.config

Item {
    id: root

    required property var bar

    implicitWidth: bar.vertical ? bar.cell : column.implicitWidth + 16
    implicitHeight: bar.vertical ? column.implicitHeight + 12 : bar.cell

    SystemClock {
        id: clock
        precision: Config.clock.time.includes("s") ? SystemClock.Seconds : SystemClock.Minutes
    }

    Column {
        id: column
        anchors.centerIn: parent
        spacing: 1

        Label {
            anchors.right: root.bar.vertical ? undefined : parent.right
            anchors.horizontalCenter: root.bar.vertical ? parent.horizontalCenter : undefined
            text: Qt.formatDateTime(clock.date, root.bar.vertical ? "HH\nmm" : Config.clock.time)
        }
        Label {
            anchors.right: root.bar.vertical ? undefined : parent.right
            anchors.horizontalCenter: root.bar.vertical ? parent.horizontalCenter : undefined
            text: Qt.formatDateTime(clock.date, root.bar.vertical ? "dd/MM" : Config.clock.date)
            color: root.bar.vertical ? Theme.textMuted : Theme.text
        }
    }
}

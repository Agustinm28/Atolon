import QtQuick
import qs.components
import qs.config

// Mes con navegación. La rueda cambia de mes y el título vuelve a hoy.
Item {
    id: root

    required property date today
    property int month: today.getMonth()
    property int year: today.getFullYear()
    readonly property var locale: Qt.locale("es")
    readonly property int start: Config.clock.weekStart % 7
    readonly property real cell: width / 7
    // Días del mes anterior que completan la primera semana.
    readonly property int lead: (new Date(year, month, 1).getDay() - start + 7) % 7

    function shift(months: int): void {
        const d = new Date(year, month + months, 1);
        month = d.getMonth();
        year = d.getFullYear();
    }

    implicitHeight: 40 + 26 + 6 * 36

    WheelHandler {
        property real sum: 0
        onWheel: event => {
            sum += event.angleDelta.y;
            if (Math.abs(sum) >= 120) {
                root.shift(sum > 0 ? -1 : 1);
                sum = 0;
            }
        }
    }

    Pressable {
        width: title.implicitWidth + 20
        height: 32
        onClicked: {
            root.month = root.today.getMonth();
            root.year = root.today.getFullYear();
        }
        Label {
            id: title
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            text: {
                const name = root.locale.standaloneMonthName(root.month);
                return name[0].toUpperCase() + name.slice(1) + " " + root.year;
            }
            font.weight: Font.DemiBold
            font.pixelSize: Theme.fontSize + 1
        }
    }
    Row {
        x: parent.width - width
        Pressable { width: 32; height: 32; onClicked: root.shift(-1); Symbol { anchors.centerIn: parent; text: "chevron_left" } }
        Pressable { width: 32; height: 32; onClicked: root.shift(1); Symbol { anchors.centerIn: parent; text: "chevron_right" } }
    }

    Repeater {
        model: 7
        Label {
            required property int index
            x: index * root.cell
            y: 40
            width: root.cell
            height: 26
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: Theme.textMuted
            text: root.locale.standaloneDayName((index + root.start) % 7, Locale.ShortFormat).slice(0, 2)
        }
    }
    Repeater {
        model: 42
        Item {
            id: day
            required property int index
            readonly property date value: new Date(root.year, root.month, index - root.lead + 1)
            readonly property bool isToday: value.toDateString() === root.today.toDateString()
            x: (index % 7) * root.cell
            y: 66 + Math.floor(index / 7) * 36
            width: root.cell
            height: 36

            Rectangle {
                anchors.centerIn: parent
                visible: day.isToday
                width: 32
                height: 32
                radius: Math.min(16, Theme.radiusSmall + 6)
                color: Theme.accent
            }
            Label {
                anchors.centerIn: parent
                text: day.value.getDate()
                color: day.isToday ? Theme.accentText : day.value.getMonth() === root.month ? Theme.text : Theme.textMuted
                opacity: day.value.getMonth() === root.month || day.isToday ? 1 : 0.5
                font.weight: day.isToday ? Font.DemiBold : Font.Normal
            }
        }
    }
}

import QtQuick
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.platform.kde
import qs.quick
import qs.services

// Red, volumen y batería. El clic abre los controles rápidos, la rueda cambia
// el volumen y el clic central silencia.
Pressable {
    id: root

    required property var bar

    implicitWidth: bar.vertical ? bar.cell : grid.implicitWidth + 20
    implicitHeight: bar.vertical ? grid.implicitHeight + 16 : bar.cell
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    highlighted: popup.open
    onClicked: event => {
        if (event.button === Qt.MiddleButton)
            Audio.toggleMute(Audio.sink);
        else
            popup.toggle();
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => Audio.setVolume(Audio.sink, Audio.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))
    }

    Grid {
        id: grid
        anchors.centerIn: parent
        columns: root.bar.vertical ? 1 : 100
        spacing: 10

        Symbol { text: "notifications_off"; visible: System.dnd && !Notifications.enabled; font.pixelSize: 18 }
        Symbol { text: Connectivity.icon; font.pixelSize: 18 }
        Symbol { text: Audio.icon(Audio.volume, Audio.muted); visible: Audio.available; font.pixelSize: 18 }
        Symbol {
            readonly property real level: UPower.displayDevice.percentage
            visible: UPower.displayDevice.isLaptopBattery
            font.pixelSize: 18
            text: !UPower.onBattery ? "battery_charging_full" : level > 0.9 ? "battery_full" : level > 0.5 ? "battery_5_bar" : level > 0.2 ? "battery_3_bar" : "battery_alert"
        }
    }

    BarPopup {
        id: popup
        bar: root.bar
        target: root
        grabFocus: true
        canvas: Qt.size(360, Math.min(640, root.bar.screen.height - root.bar.strip - 24))

        Loader {
            active: popup.open
            sourceComponent: QuickPanel {
                maxHeight: popup.canvas.height - Theme.padding * 2
                onDone: popup.open = false
            }
        }
    }
}

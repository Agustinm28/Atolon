import QtQuick
import Quickshell.Services.UPower
import qs.bar
import qs.components
import qs.config
import qs.platform.kde
import qs.quick
import qs.services

// Red, volumen y batería. El clic abre los controles rápidos, la rueda cambia
// el volumen y el clic central silencia.
BarButton {
    id: root

    readonly property real pad: (BarMetrics.slot - BarMetrics.glyph) / 2

    implicitWidth: bar.vertical ? bar.cell : grid.implicitWidth + pad * 2
    implicitHeight: bar.vertical ? grid.implicitHeight + pad * 2 : bar.cell
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    highlighted: popup.open
    onClicked: event => {
        if (event.button === Qt.MiddleButton) {
            Audio.toggleMute(Audio.sink);
            Audio.adjusted();
        } else {
            popup.toggle();
        }
    }

    WheelHandler {
        parent: root.hitArea
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            Audio.setVolume(Audio.sink, Audio.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05));
            if (!popup.open)
                Audio.adjusted();
        }
    }

    Grid {
        id: grid
        anchors.centerIn: parent
        // Con columnas de más, Grid suma una separación al final.
        rows: root.bar.vertical ? -1 : 1
        columns: root.bar.vertical ? 1 : -1
        // El mismo paso que los íconos de la bandeja.
        spacing: BarMetrics.slot + BarMetrics.gap - BarMetrics.glyph

        Symbol { text: "notifications_off"; visible: System.dnd && !Notifications.enabled; font.pixelSize: BarMetrics.glyph }
        Symbol { text: Connectivity.icon; font.pixelSize: BarMetrics.glyph }
        Symbol { text: Audio.icon(Audio.volume, Audio.muted); visible: Audio.available; font.pixelSize: BarMetrics.glyph }
        Symbol {
            readonly property real level: UPower.displayDevice.percentage
            visible: UPower.displayDevice.isLaptopBattery
            font.pixelSize: BarMetrics.glyph
            text: !UPower.onBattery ? "battery_charging_full" : level > 0.9 ? "battery_full" : level > 0.5 ? "battery_5_bar" : level > 0.2 ? "battery_3_bar" : "battery_alert"
        }
    }

    BarPopup {
        id: popup
        bar: root.bar
        target: root
        grabFocus: true
        canvas: Qt.size(Math.max(360, Math.min(760, root.bar.screen.width - (root.bar.vertical ? root.bar.strip : 0) - 24)), Math.min(640, root.bar.screen.height - root.bar.strip - 24))

        Loader {
            active: popup.open
            sourceComponent: QuickPanel {
                maxHeight: popup.canvas.height - Theme.padding * 2
                maxWidth: popup.canvas.width - Theme.padding * 2
                onDone: popup.open = false
            }
        }
    }
}

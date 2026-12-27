import QtQuick
import qs.platform.kde
import qs.services

DetailPage {
    id: root

    signal done

    title: "Wi-Fi"
    switchable: true
    checked: Connectivity.wifiOn
    onToggled: Connectivity.setWifi(!Connectivity.wifiOn)
    settingsText: "Más opciones de red"
    onSettings: {
        Desktop.openAtolonSettings("network");
        done();
    }

    WifiList {
        width: parent.width
        onHandedOff: root.done()
    }
}

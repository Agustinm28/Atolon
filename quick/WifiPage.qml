import QtQuick
import qs.platform.kde
import qs.services
import qs.config

DetailPage {
    id: root

    signal done

    title: "Wi-Fi"
    switchable: true
    checked: Connectivity.wifiOn
    onToggled: Connectivity.setWifi(!Connectivity.wifiOn)
    settingsText: I18n.tr("Más opciones de red")
    onSettings: {
        Desktop.openAtolonSettings("network");
        done();
    }

    WifiList {
        width: parent.width
        onHandedOff: root.done()
    }
}

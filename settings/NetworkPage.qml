import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.platform.kde
import qs.quick
import qs.services

Column {
    id: root

    width: parent ? parent.width : 0
    spacing: 20
    Component.onCompleted: {
        NetworkProfiles.error = "";
        NetworkProfiles.refresh();
        NetworkProfiles.watching = true;
    }
    Component.onDestruction: NetworkProfiles.watching = false

    Label {
        visible: NetworkProfiles.error !== ""
        width: parent.width
        text: I18n.tr("No se pudo completar: ") + NetworkProfiles.error
        color: Theme.attention
        wrapMode: Text.Wrap
        maximumLineCount: 4
    }

    Group {
        title: I18n.tr("Estado")
        Label {
            visible: links.count === 0
            x: 16
            height: 48
            verticalAlignment: Text.AlignVCenter
            text: I18n.tr("Sin conexión")
            color: Theme.textMuted
        }
        Repeater {
            id: links
            model: ScriptModel { values: NetworkProfiles.links.filter(l => l.connected); objectProp: "device" }
            ExpandRow {
                required property var modelData
                icon: NetworkProfiles.icon(modelData.type)
                title: NetworkProfiles.kind(modelData.type) + " (" + modelData.device + ")"
                note: I18n.tr("Conectada") + (modelData.speed && !modelData.speed.startsWith("unknown") ? " · " + modelData.speed : "")
                active: true
                InfoRow { title: I18n.tr("Dirección IPv4"); value: modelData.ip4 }
                InfoRow { title: I18n.tr("Puerta de enlace"); value: modelData.gateway }
                InfoRow { title: "DNS"; value: modelData.dns }
                InfoRow { title: I18n.tr("Dirección IPv6"); value: modelData.ip6 }
                InfoRow { title: I18n.tr("Dirección MAC"); value: modelData.mac }
            }
        }
        SwitchOption {
            visible: Connectivity.canFly
            title: I18n.tr("Modo avión")
            note: I18n.tr("Apaga el Wi-Fi y el Bluetooth")
            checked: Connectivity.airplane
            onToggled: v => Connectivity.setAirplane(v)
        }
    }

    Group {
        visible: Connectivity.wifi !== null
        title: "Wi-Fi"
        SwitchOption {
            title: I18n.tr("Usar Wi-Fi")
            checked: Connectivity.wifiOn
            onToggled: v => Connectivity.setWifi(v)
        }
        Loader {
            x: 6
            width: parent.width - 12
            active: Connectivity.wifiOn
            sourceComponent: WifiList {}
        }
    }

    Group {
        visible: NetworkProfiles.profiles.length > 0
        title: I18n.tr("Conexiones guardadas")
        Repeater {
            model: ScriptModel { values: NetworkProfiles.profiles; objectProp: "uuid" }
            NetworkProfile {
                required property var modelData
                profile: modelData
            }
        }
    }

    ActionButton { text: I18n.tr("Más opciones de red"); onClicked: Desktop.openSettings("kcm_networkmanagement") }
}

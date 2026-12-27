import QtQuick
import qs.components
import qs.config
import qs.platform.kde
import qs.services

DetailPage {
    id: root

    signal done

    title: "Bluetooth"
    switchable: true
    checked: Connectivity.bluetoothOn
    onToggled: Connectivity.setBluetooth(!Connectivity.bluetoothOn)
    settingsText: I18n.tr("Más opciones de Bluetooth")
    onSettings: {
        Desktop.openAtolonSettings("bluetooth");
        done();
    }

    Binding {
        target: Connectivity.adapter
        when: Connectivity.bluetoothOn
        property: "discovering"
        value: true
        restoreMode: Binding.RestoreNone
    }
    Component.onDestruction: if (Connectivity.bluetoothOn) Connectivity.adapter.discovering = false

    Label {
        visible: Connectivity.devices.length === 0
        width: parent.width
        height: visible ? 60 : 0
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: Theme.textMuted
        text: Connectivity.bluetoothOn ? I18n.tr("Buscando dispositivos…") : I18n.tr("El Bluetooth está apagado")
    }
    // Los conectados llevan fondo: sin espacio, dos seguidos parecen uno solo.
    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: Connectivity.devices

            DetailRow {
                required property var modelData
                highlighted: modelData.connected
                icon: Connectivity.deviceIcon(modelData)
                title: modelData.name
                note: Connectivity.deviceNote(modelData)
                onClicked: {
                    if (modelData.connected)
                        modelData.disconnect();
                    else if (modelData.paired)
                        modelData.connect();
                    else
                        modelData.pair();
                }
            }
        }
    }
}

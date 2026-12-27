import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.platform.kde
import qs.quick as Quick
import qs.services

Column {
    id: root

    readonly property var paired: Connectivity.devices.filter(d => d.paired)
    readonly property var found: Connectivity.devices.filter(d => !d.paired)

    width: parent ? parent.width : 0
    spacing: 20

    component Empty: Label {
        x: 16
        height: 48
        verticalAlignment: Text.AlignVCenter
        color: Theme.textMuted
    }

    // Busca dispositivos solo mientras esta página está a la vista.
    Binding {
        target: Connectivity.adapter
        when: Connectivity.bluetoothOn
        property: "discovering"
        value: true
        restoreMode: Binding.RestoreNone
    }
    Component.onDestruction: if (Connectivity.bluetoothOn) Connectivity.adapter.discovering = false

    Group {
        Empty { visible: Connectivity.adapter === null; text: "Este equipo no tiene Bluetooth" }
        SwitchOption {
            visible: Connectivity.adapter !== null
            title: "Usar Bluetooth"
            checked: Connectivity.bluetoothOn
            onToggled: v => Connectivity.setBluetooth(v)
        }
        SwitchOption {
            visible: Connectivity.bluetoothOn
            title: "Visible para otros dispositivos"
            note: Connectivity.adapter ? "Aparece como «" + Connectivity.adapter.name + "»" : ""
            checked: Connectivity.adapter?.discoverable ?? false
            onToggled: v => Connectivity.adapter.discoverable = v
        }
    }

    Group {
        visible: Connectivity.bluetoothOn
        title: "Tus dispositivos"
        Empty { visible: root.paired.length === 0; text: "Todavía no vinculaste ningún dispositivo" }
        Repeater {
            model: ScriptModel { values: root.paired }
            ExpandRow {
                id: entry
                required property var modelData
                icon: Connectivity.deviceIcon(modelData)
                title: modelData.name
                note: Connectivity.deviceNote(modelData)
                active: modelData.connected
                trailing: ActionButton {
                    text: entry.modelData.connected ? "Desconectar" : "Conectar"
                    onClicked: entry.modelData.connected ? entry.modelData.disconnect() : entry.modelData.connect()
                }
                SwitchOption {
                    title: "Conectar automáticamente"
                    note: "Acepta la conexión cuando el dispositivo la inicia"
                    checked: entry.modelData.trusted
                    onToggled: v => entry.modelData.trusted = v
                }
                InfoRow { title: "Dirección"; value: entry.modelData.address }
                Item {
                    width: parent.width
                    height: 46
                    ConfirmButton {
                        x: parent.width - width - 16
                        anchors.verticalCenter: parent.verticalCenter
                        label: "Olvidar"
                        question: "¿Desvincular?"
                        onConfirmed: entry.modelData.forget()
                    }
                }
            }
        }
    }

    Group {
        visible: Connectivity.bluetoothOn
        title: "Dispositivos cercanos"
        Empty { visible: root.found.length === 0; text: "Buscando… Poné el dispositivo en modo de vinculación" }
        Repeater {
            model: ScriptModel { values: root.found }
            Quick.DetailRow {
                required property var modelData
                x: 6
                width: parent.width - 12
                icon: Connectivity.deviceIcon(modelData)
                title: modelData.name
                note: Connectivity.deviceNote(modelData) || "Clic para vincular"
                onClicked: modelData.pairing ? modelData.cancelPair() : modelData.pair()
            }
        }
    }

    ActionButton { text: "Más opciones de Bluetooth"; onClicked: Desktop.openSettings("kcm_bluetooth") }
}

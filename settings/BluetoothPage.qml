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
        Empty { visible: Connectivity.adapter === null; text: I18n.tr("Este equipo no tiene Bluetooth") }
        SwitchOption {
            visible: Connectivity.adapter !== null
            title: I18n.tr("Usar Bluetooth")
            checked: Connectivity.bluetoothOn
            onToggled: v => Connectivity.setBluetooth(v)
        }
        SwitchOption {
            visible: Connectivity.bluetoothOn
            title: I18n.tr("Visible para otros dispositivos")
            note: Connectivity.adapter ? I18n.tr("Aparece como «%1»").arg(Connectivity.adapter.name) : ""
            checked: Connectivity.adapter?.discoverable ?? false
            onToggled: v => Connectivity.adapter.discoverable = v
        }
    }

    Group {
        visible: Connectivity.bluetoothOn
        title: I18n.tr("Tus dispositivos")
        Empty { visible: root.paired.length === 0; text: I18n.tr("Todavía no vinculaste ningún dispositivo") }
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
                    text: entry.modelData.connected ? I18n.tr("Desconectar") : I18n.tr("Conectar")
                    onClicked: entry.modelData.connected ? entry.modelData.disconnect() : entry.modelData.connect()
                }
                SwitchOption {
                    title: I18n.tr("Conectar automáticamente")
                    note: I18n.tr("Acepta la conexión cuando el dispositivo la inicia")
                    checked: entry.modelData.trusted
                    onToggled: v => entry.modelData.trusted = v
                }
                // Solo los de audio conectados tienen una tarjeta de sonido.
                Repeater {
                    model: entry.modelData.connected ? Sound.cards : null
                    SelectOption {
                        required property var model
                        readonly property var card: model.PulseObject
                        readonly property bool own: card.name === "bluez_card." + entry.modelData.address.replace(/:/g, "_")
                        visible: own && options.length > 0
                        title: I18n.tr("Códec")
                        note: I18n.tr("Los de llamadas usan el micrófono y suenan con menos calidad")
                        options: own ? Sound.codecs(card).map(c => ({ value: c.value, text: c.text, note: c.call ? I18n.tr("Llamadas") : I18n.tr("Música") })) : []
                        current: card.activeProfileIndex
                        onPicked: v => card.activeProfileIndex = v
                    }
                }
                InfoRow { title: I18n.tr("Dirección"); value: entry.modelData.address }
                Item {
                    width: parent.width
                    height: 46
                    ConfirmButton {
                        x: parent.width - width - 16
                        anchors.verticalCenter: parent.verticalCenter
                        label: I18n.tr("Olvidar")
                        question: I18n.tr("¿Desvincular?")
                        onConfirmed: entry.modelData.forget()
                    }
                }
            }
        }
    }

    Group {
        visible: Connectivity.bluetoothOn
        title: I18n.tr("Dispositivos cercanos")
        Empty { visible: root.found.length === 0; text: I18n.tr("Buscando… Poné el dispositivo en modo de vinculación") }
        Repeater {
            model: ScriptModel { values: root.found }
            Quick.DetailRow {
                required property var modelData
                x: 6
                width: parent.width - 12
                icon: Connectivity.deviceIcon(modelData)
                title: modelData.name
                note: Connectivity.deviceNote(modelData) || I18n.tr("Clic para vincular")
                onClicked: modelData.pairing ? modelData.cancelPair() : modelData.pair()
            }
        }
    }

    ActionButton { text: I18n.tr("Más opciones de Bluetooth"); onClicked: Desktop.openSettings("kcm_bluetooth") }
}

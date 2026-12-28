import QtQuick
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.platform.kde
import qs.services

Item {
    id: root

    property real maxHeight: 560
    // Lo que puede ocupar el sonido, que muestra dos columnas.
    property real maxWidth: 348
    property string page: ""

    signal done

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values.find(p => p.trackTitle) ?? null
    readonly property var profiles: [PowerProfile.PowerSaver, PowerProfile.Balanced].concat(PowerProfiles.hasPerformanceProfile ? [PowerProfile.Performance] : [])

    readonly property var specs: ({
        wifi: {
            available: Connectivity.wifi !== null,
            icon: Connectivity.wifiOn ? "wifi" : "wifi_off",
            label: Connectivity.active ? Connectivity.active.name : "Wi-Fi",
            active: Connectivity.wifiOn,
            page: "wifi",
            run: () => Connectivity.setWifi(!Connectivity.wifiOn)
        },
        bluetooth: {
            available: Connectivity.adapter !== null,
            icon: Connectivity.bluetoothOn ? "bluetooth" : "bluetooth_disabled",
            label: Connectivity.connectedDevices.length === 1 ? Connectivity.connectedDevices[0].name
                : Connectivity.connectedDevices.length > 1 ? Connectivity.connectedDevices.length + I18n.tr(" conectados") : "Bluetooth",
            active: Connectivity.bluetoothOn,
            page: "bluetooth",
            run: () => Connectivity.setBluetooth(!Connectivity.bluetoothOn)
        },
        airplane: {
            available: Connectivity.canFly,
            icon: "flight",
            label: I18n.tr("Modo avión"),
            active: Connectivity.airplane,
            page: "",
            run: () => Connectivity.setAirplane(!Connectivity.airplane)
        },
        nightlight: {
            available: true,
            icon: "nightlight",
            label: I18n.tr("Luz nocturna"),
            active: System.nightActive,
            page: "",
            run: () => System.toggleNight()
        },
        dnd: {
            available: true,
            icon: System.dnd ? "notifications_off" : "notifications",
            label: I18n.tr("No molestar"),
            active: System.dnd,
            page: "",
            run: () => System.setDnd(!System.dnd)
        },
        power: {
            available: Power.hasProfiles,
            icon: PowerProfiles.profile === PowerProfile.PowerSaver ? "eco" : PowerProfiles.profile === PowerProfile.Performance ? "bolt" : "balance",
            label: PowerProfiles.profile === PowerProfile.PowerSaver ? I18n.tr("Ahorro") : PowerProfiles.profile === PowerProfile.Performance ? I18n.tr("Rendimiento") : I18n.tr("Equilibrado"),
            active: PowerProfiles.profile !== PowerProfile.Balanced,
            page: "",
            run: () => PowerProfiles.profile = root.profiles[(root.profiles.indexOf(PowerProfiles.profile) + 1) % root.profiles.length]
        }
    })

    width: page === "audio" ? maxWidth : 348
    height: loader.height

    Loader {
        id: loader
        width: parent.width
        sourceComponent: ({ wifi, bluetooth, audio })[root.page] ?? main
    }

    Component { id: wifi; WifiPage { maxHeight: root.maxHeight; onBack: root.page = ""; onDone: root.done() } }
    Component { id: bluetooth; BluetoothPage { maxHeight: root.maxHeight; onBack: root.page = ""; onDone: root.done() } }
    Component { id: audio; AudioPage { maxHeight: root.maxHeight; onBack: root.page = ""; onDone: root.done() } }

    Component {
        id: main

        Column {
            topPadding: 8
            spacing: 8

            Grid {
                x: 8
                columns: 2
                spacing: 8

                Repeater {
                    // Compara por contenido para no recrear los botones con cada cambio de estado.
                    model: Array.from(Config.quick.tiles).filter(id => id in root.specs)

                    QuickTile {
                        required property string modelData
                        readonly property var spec: root.specs[modelData]
                        visible: spec.available
                        width: 162
                        icon: spec.icon
                        label: spec.label
                        active: spec.active
                        expandable: spec.page !== ""
                        onToggled: spec.run()
                        onExpanded: root.page = spec.page
                    }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Theme.border }

            Column {
                x: 8
                width: parent.width - 16

                Repeater {
                    model: Config.quick.brightness ? System.displays : null

                    SliderRow {
                        id: display
                        required property string displayName
                        required property string label
                        required property int brightness
                        required property int maxBrightness
                        width: parent.width
                        icon: "brightness_6"
                        title: label
                        value: maxBrightness > 0 ? brightness / maxBrightness : 0
                        // Nunca llega a cero: algunos monitores se apagan por completo.
                        onMoved: v => System.setBrightness(displayName, Math.round(Math.max(0.01, v) * maxBrightness))
                    }
                }
                SliderRow {
                    visible: Audio.available
                    width: parent.width
                    icon: Audio.icon(Audio.volume, Audio.muted)
                    title: Audio.muted ? I18n.tr("Silenciado") : I18n.tr("Volumen")
                    iconEnabled: true
                    value: Audio.volume
                    dimmed: Audio.muted
                    expandable: true
                    onIconClicked: Audio.toggleMute(Audio.sink)
                    onMoved: v => Audio.setVolume(Audio.sink, v)
                    onExpanded: root.page = "audio"
                }
            }

            Loader {
                x: 8
                active: Config.quick.media && root.player !== null
                visible: active
                sourceComponent: MediaCard { width: root.width - 16; player: root.player }
            }

            Item {
                width: parent.width
                height: 40

                Rectangle { width: parent.width; height: 1; color: Theme.border }
                Label {
                    x: 12
                    y: 6
                    height: 32
                    verticalAlignment: Text.AlignVCenter
                    visible: UPower.displayDevice.isLaptopBattery
                    text: Math.round(UPower.displayDevice.percentage * 100) + I18n.tr(" % de batería")
                }
                Pressable {
                    x: parent.width - width - 4
                    y: 6
                    width: 32
                    height: 32
                    onClicked: {
                        Desktop.openSettings("");
                        root.done();
                    }
                    Symbol { anchors.centerIn: parent; text: "settings" }
                }
            }
        }
    }
}

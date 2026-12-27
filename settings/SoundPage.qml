import QtQuick
import org.kde.plasma.private.volume as Volume
import qs.components
import qs.config
import qs.platform.kde
import qs.quick
import qs.services

Column {
    id: root

    width: parent ? parent.width : 0
    spacing: 20

    component Empty: Label {
        x: 16
        height: 48
        verticalAlignment: Text.AlignVCenter
        color: Theme.textMuted
    }

    Group {
        title: "Salida"
        Empty { visible: sinks.count === 0; text: "No hay salidas de sonido disponibles" }
        Repeater {
            id: sinks
            model: Sound.sinks
            SoundDevice {
                id: sink
                required property var model
                device: model.PulseObject
                icon: "speaker"

                Option {
                    title: "Probar"
                    note: "Reproduce un sonido en cada altavoz"
                    Row {
                        spacing: 8
                        Repeater {
                            model: sink.device.default ? sink.device.rawChannels.length : 0
                            ActionButton {
                                required property int index
                                readonly property string channel: sink.device.rawChannels[index]
                                text: ({ "front-left": "Izquierdo", "front-right": "Derecho" })[channel] ?? sink.device.channels[index]
                                highlighted: test.playingChannels.includes(channel)
                                onClicked: test.testChannel(channel)
                            }
                        }
                    }
                    Volume.SpeakerTest { id: test; sink: sink.device }
                }
            }
        }
    }

    Group {
        title: "Entrada"
        Empty { visible: sources.count === 0; text: "No hay micrófonos disponibles" }
        Repeater {
            id: sources
            model: Sound.sources
            SoundDevice {
                id: source
                required property var model
                device: model.PulseObject
                icon: "mic"
                input: true

                Option {
                    title: "Nivel"
                    note: "Hablá para comprobar que el micrófono funciona"
                    Rectangle {
                        width: 200
                        height: 6
                        radius: 3
                        color: Theme.surfaceHover
                        // Solo escucha el micrófono mientras esta página está abierta.
                        Volume.VolumeMonitor { id: monitor; target: source.device.default ? source.device : null }
                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, monitor.volume))
                            height: parent.height
                            radius: 3
                            color: Theme.accent
                        }
                    }
                }
            }
        }
    }

    Group {
        title: "Aplicaciones"
        Empty { visible: streams.count === 0; text: "Ninguna aplicación está reproduciendo sonido" }
        Repeater {
            id: streams
            model: Sound.streams
            Column {
                id: stream
                required property var model
                readonly property var item: model.PulseObject
                readonly property string app: item.client?.properties["application.name"] || item.client?.name || ""
                width: parent.width
                topPadding: 8

                Label {
                    x: 16
                    width: parent.width - 32
                    text: stream.app && stream.app !== stream.item.name ? stream.app + " · " + stream.item.name : stream.app || stream.item.name
                    font.pixelSize: Theme.fontSize + 1
                }
                SliderRow {
                    x: 8
                    width: parent.width - 20
                    wheel: false
                    icon: Audio.icon(value, dimmed)
                    value: Sound.level(stream.item)
                    dimmed: stream.item.muted
                    onIconClicked: stream.item.muted = !stream.item.muted
                    onMoved: v => Sound.setLevel(stream.item, v)
                }
                SelectOption {
                    visible: sinks.count > 1
                    title: "Se escucha en"
                    options: {
                        const found = [];
                        for (let i = 0; i < sinks.count; i++) {
                            const device = sinks.itemAt(i)?.device;
                            if (device)
                                found.push({ value: device.index, text: device.description });
                        }
                        return found;
                    }
                    current: stream.item.deviceIndex
                    onPicked: v => stream.item.deviceIndex = v
                }
            }
        }
    }

    Group {
        title: "Perfiles de los dispositivos"
        visible: cards.count > 0
        Repeater {
            id: cards
            model: Sound.cards
            SelectOption {
                required property var model
                readonly property var card: model.PulseObject
                title: Sound.cardName(card)
                options: Sound.usable(card.profiles).filter(p => !p.out || p.value === current)
                current: card.activeProfileIndex
                onPicked: v => card.activeProfileIndex = v
            }
        }
    }

    Group {
        title: "Teclas de volumen"
        NumberOption {
            title: "Cambio por pulsación"
            from: 1
            to: 20
            unit: " %"
            value: Sound.config.volumeStep
            onChanged: v => { Sound.config.volumeStep = v; Sound.config.save(); }
        }
        SwitchOption {
            title: "Sonido al cambiar el volumen"
            checked: Sound.config.audioFeedback
            onToggled: v => { Sound.config.audioFeedback = v; Sound.config.save(); }
        }
    }

    ActionButton { text: "Más opciones de sonido"; onClicked: Desktop.openSettings("kcm_pulseaudio") }
}

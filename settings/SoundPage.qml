import QtQuick
import Quickshell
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
        title: I18n.tr("Salida")
        Empty { visible: sinks.count === 0; text: I18n.tr("No hay salidas de sonido disponibles") }
        Repeater {
            id: sinks
            model: Sound.sinks
            SoundDevice {
                id: sink
                required property var model
                device: model.PulseObject
                icon: "speaker"

                Option {
                    title: I18n.tr("Probar")
                    note: I18n.tr("Reproduce un sonido en cada altavoz")
                    Row {
                        spacing: 8
                        Repeater {
                            model: sink.device.default ? sink.device.rawChannels.length : 0
                            ActionButton {
                                required property int index
                                readonly property string channel: sink.device.rawChannels[index]
                                text: ({ "front-left": I18n.tr("Izquierdo"), "front-right": I18n.tr("Derecho") })[channel] ?? sink.device.channels[index]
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
        title: I18n.tr("Entrada")
        Empty { visible: sources.count === 0; text: I18n.tr("No hay micrófonos disponibles") }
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
                    title: I18n.tr("Nivel")
                    note: I18n.tr("Hablá para comprobar que el micrófono funciona")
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
        title: I18n.tr("Aplicaciones")
        Empty { visible: streams.count === 0; text: I18n.tr("Ninguna aplicación está reproduciendo sonido") }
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
                    iconEnabled: true
                    icon: Audio.icon(value, dimmed)
                    value: Sound.level(stream.item)
                    dimmed: stream.item.muted
                    onIconClicked: stream.item.muted = !stream.item.muted
                    onMoved: v => Sound.setLevel(stream.item, v)
                }
                SelectOption {
                    visible: sinks.count > 1
                    title: I18n.tr("Se escucha en")
                    note: Sound.stuck === stream.item.index ? I18n.tr("Esta app no deja cambiar la salida") : ""
                    options: {
                        const found = [];
                        for (let i = 0; i < sinks.count; i++) {
                            const device = sinks.itemAt(i)?.device;
                            if (device)
                                found.push({ value: device.index, text: device.description });
                        }
                        return found;
                    }
                    current: Sound.output(stream.item)
                    onPicked: v => Sound.move(stream.item, v)
                }
            }
        }
    }

    Group {
        title: I18n.tr("Perfiles de los dispositivos")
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
        title: I18n.tr("Teclas de volumen")
        NumberOption {
            title: I18n.tr("Cambio por pulsación")
            from: 1
            to: 20
            unit: I18n.tr(" %")
            value: Sound.config.volumeStep
            onChanged: v => { Sound.config.volumeStep = v; Sound.config.save(); }
        }
        SwitchOption {
            title: I18n.tr("Indicador en pantalla")
            note: I18n.tr("Muestra el volumen al usar las teclas, en lugar del aviso de Plasma")
            checked: Config.osd.enabled
            onToggled: v => Config.osd.enabled = v
        }
        SwitchOption {
            visible: Config.osd.enabled && Quickshell.screens.length > 1
            title: I18n.tr("Indicador en todos los monitores")
            note: I18n.tr("Si no, aparece solo en el que estás usando")
            checked: Config.osd.allScreens
            onToggled: v => Config.osd.allScreens = v
        }
        SwitchOption {
            title: I18n.tr("Sonido al cambiar el volumen")
            checked: Sound.config.audioFeedback
            onToggled: v => { Sound.config.audioFeedback = v; Sound.config.save(); }
        }
    }

    ActionButton { text: I18n.tr("Más opciones de sonido"); onClicked: Desktop.openSettings("kcm_pulseaudio") }
}

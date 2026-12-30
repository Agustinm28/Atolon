import QtQuick
import Quickshell.Services.Pipewire
import qs.components
import qs.config
import qs.platform.kde
import qs.services

DetailPage {
    id: root

    signal done

    title: I18n.tr("Sonido")
    settingsText: I18n.tr("Más opciones de sonido")
    onSettings: {
        Desktop.openAtolonSettings("sound");
        done();
    }

    PwObjectTracker { objects: Audio.streams }

    component Heading: Label {
        x: 10
        height: visible ? 30 : 0
        verticalAlignment: Text.AlignVCenter
        color: Theme.textMuted
        font.weight: Font.DemiBold
    }

    Heading { text: I18n.tr("Salida"); visible: Audio.sinks.length > 0 }
    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: Audio.sinks
            DetailRow {
                required property var modelData
                height: 38
                highlighted: modelData === Audio.sink
                icon: "speaker"
                title: Audio.label(modelData)
                trailing: highlighted ? "check" : ""
                onClicked: Audio.setDefault(modelData)
            }
        }
    }

    Heading { text: I18n.tr("Entrada"); visible: Audio.sources.length > 0 }
    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: Audio.sources
            DetailRow {
                required property var modelData
                height: 38
                highlighted: modelData === Audio.source
                icon: "mic"
                title: Audio.label(modelData)
                trailing: highlighted ? "check" : ""
                onClicked: Audio.setDefault(modelData)
            }
        }
    }

    split: true
    side: [
        Heading { text: I18n.tr("Mezclador") },
        Label {
            visible: Audio.streams.length === 0
            x: 10
            width: parent.width - 20
            height: visible ? 38 : 0
            verticalAlignment: Text.AlignVCenter
            text: I18n.tr("Ninguna aplicación está reproduciendo sonido")
        },
        Repeater {
            model: Audio.streams
            SliderRow {
                required property var modelData
                x: 4
                width: parent.width - 8
                icon: Audio.icon(value, dimmed)
                title: modelData.properties["application.name"] || Audio.label(modelData)
                iconEnabled: true
                // Si la lista no entra, la rueda la desplaza en vez de cambiar el nivel.
                wheel: !root.sideScrolls
                value: modelData.audio ? modelData.audio.volume : 0
                dimmed: modelData.audio !== null && modelData.audio.muted
                onIconClicked: Audio.toggleMute(modelData)
                onMoved: v => Audio.setVolume(modelData, v)
            }
        }
    ]
}

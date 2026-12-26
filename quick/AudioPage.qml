import QtQuick
import Quickshell.Services.Pipewire
import qs.components
import qs.config
import qs.platform.kde
import qs.services

DetailPage {
    id: root

    signal done

    title: "Sonido"
    settingsText: "Más opciones de sonido"
    onSettings: {
        Desktop.openSettings("kcm_pulseaudio");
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

    Heading { text: "Salida"; visible: Audio.sinks.length > 0 }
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

    Heading { text: "Entrada"; visible: Audio.sources.length > 0 }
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

    Heading { text: "Aplicaciones"; visible: Audio.streams.length > 0 }
    Repeater {
        model: Audio.streams
        Column {
            id: stream
            required property var modelData
            width: parent.width
            Label {
                x: 10
                width: parent.width - 20
                text: stream.modelData.properties["application.name"] || Audio.label(stream.modelData)
            }
            SliderRow {
                width: parent.width
                icon: Audio.icon(value, dimmed)
                value: stream.modelData.audio ? stream.modelData.audio.volume : 0
                dimmed: stream.modelData.audio !== null && stream.modelData.audio.muted
                onIconClicked: Audio.toggleMute(stream.modelData)
                onMoved: v => Audio.setVolume(stream.modelData, v)
            }
        }
    }
}

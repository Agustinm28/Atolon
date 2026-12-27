pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool available: sink !== null && sink.audio !== null
    readonly property real volume: available ? sink.audio.volume : 0
    readonly property bool muted: available && sink.audio.muted

    // Un cambio hecho sin un control a la vista, como la rueda sobre la barra.
    signal adjusted

    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio)
    readonly property var sinks: nodes.filter(n => n.isSink && !n.isStream)
    readonly property var sources: nodes.filter(n => !n.isSink && !n.isStream)
    readonly property var streams: nodes.filter(n => n.type === PwNodeType.AudioOutStream)

    // El volumen de un nodo solo se puede leer y cambiar mientras se lo sigue.
    PwObjectTracker { objects: [root.sink, root.source].filter(n => n) }

    function icon(volume: real, muted: bool): string {
        return muted ? "volume_off" : volume <= 0 ? "volume_mute" : volume < 0.5 ? "volume_down" : "volume_up";
    }
    function label(node: var): string {
        return node.nickname || node.description || node.name;
    }
    function setVolume(node: var, volume: real): void {
        if (!node || !node.audio)
            return;
        node.audio.muted = false;
        node.audio.volume = Math.max(0, Math.min(1, volume));
    }
    function toggleMute(node: var): void {
        if (node && node.audio)
            node.audio.muted = !node.audio.muted;
    }
    function setDefault(node: var): void {
        if (node.isSink)
            Pipewire.preferredDefaultAudioSink = node;
        else
            Pipewire.preferredDefaultAudioSource = node;
    }
}

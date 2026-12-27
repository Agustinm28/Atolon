pragma Singleton
import QtQuick
import Quickshell
import org.kde.plasma.private.volume as Volume

// Dispositivos y aplicaciones de sonido, con los mismos modelos que usa Plasma.
// El rol PulseObject de cada fila tiene volume, muted, ports, default, etc.
Singleton {
    id: root

    // Valor de Pulse para el 100 %.
    readonly property int full: 65536

    readonly property alias sinks: sinkFilter
    readonly property alias sources: sourceFilter
    readonly property alias streams: streamFilter
    readonly property alias cards: cardModel
    readonly property alias config: globalConfig

    Volume.PulseObjectFilterModel { id: sinkFilter; sourceModel: Volume.SinkModel {} filterOutInactiveDevices: true }
    // Los monitores de cada salida también figuran como entradas.
    Volume.PulseObjectFilterModel {
        id: sourceFilter
        sourceModel: Volume.SourceModel {}
        filterOutInactiveDevices: true
        filters: [{ role: "Name", value: name => !name.endsWith(".monitor") }]
    }
    Volume.PulseObjectFilterModel {
        id: streamFilter
        sourceModel: Volume.SinkInputModel {}
        filters: [{ role: "VirtualStream", value: false }]
    }
    Volume.CardModel { id: cardModel }
    Volume.GlobalConfig { id: globalConfig }

    function level(item: var): real { return item.volume / full; }
    function setLevel(item: var, value: real): void {
        item.muted = false;
        item.volume = Math.round(Math.max(0, Math.min(1, value)) * full);
    }
    function usable(entries: var): var {
        return Array.from(entries).map((entry, index) => ({ value: index, text: entry.description, out: entry.availability === Volume.Profile.Unavailable }));
    }
    // Cada códec Bluetooth es un perfil, con el nombre al final de la descripción:
    // «High Fidelity Playback (A2DP Sink, codec AAC)».
    function codecs(card: var): var {
        return Array.from(card.profiles).map((profile, index) => ({
            value: index, text: profile.description.match(/,\s*\S+\s+([^,()]+)\)$/)?.[1] ?? "", priority: profile.priority,
            call: profile.name.startsWith("headset"), out: profile.availability === Volume.Profile.Unavailable
        })).filter(c => c.text && (!c.out || c.value === card.activeProfileIndex)).sort((a, b) => b.priority - a.priority);
    }
    function cardName(card: var): string {
        return card.properties["device.description"] || card.name;
    }
}

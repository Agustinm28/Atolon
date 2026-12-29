pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Qué reproductor corresponde a cada ventana.
Singleton {
    id: root

    // playerctld repite al último de los otros.
    readonly property var list: Mpris.players.values.filter(p => !/\.playerctld$/.test(p.dbusName) && usable(p))

    // Con algo cargado: también en pausa, para poder seguir.
    function usable(player: var): bool {
        return player.playbackState !== MprisPlaybackState.Stopped && player.canTogglePlaying;
    }
    function key(id: string): string {
        return (id || "").replace(/\.desktop$/, "").toLowerCase();
    }
    // El nombre cubre las que se instalan con otro id, como las de Flatpak.
    function belongs(player: var, app: string, name: string): bool {
        const id = key(app), entry = key(player.desktopEntry);
        return entry !== "" && entry === id || name !== "" && player.identity.toLowerCase() === name.toLowerCase();
    }
    // Una app web usa el reproductor de su navegador.
    function hosted(player: var, app: string): bool {
        const web = /^(chrome|chromium|brave|msedge|vivaldi)-.+/.exec(key(app));
        return web !== null && key(player.desktopEntry).includes(web[1].replace("ms", ""));
    }
    // Un navegador puede publicar lo mismo dos veces: gana el que suena y deja cambiar de tema.
    function best(players: var): var {
        const points = p => (p.isPlaying ? 2 : 0) + (p.canGoNext || p.canGoPrevious ? 1 : 0);
        return players.reduce((a, b) => a && points(a) >= points(b) ? a : b, null);
    }

    // El que nombra el título de la ventana.
    function titled(app: string, name: string, title: string): var {
        return best(list.filter(p => p.trackTitle && title.includes(p.trackTitle) && (belongs(p, app, name) || hosted(p, app))));
    }
    // El de la app, sin saber en qué ventana está.
    function any(app: string, name: string): var {
        return best(list.filter(p => belongs(p, app, name)));
    }
}

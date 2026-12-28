pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Catálogo de aplicaciones instaladas y búsqueda.
Singleton {
    id: root

    // El catálogo avisa app por app mientras se lee. La lista se arma una sola
    // vez al terminar, y solo si cambió: si no, los menús volverían al principio.
    property var list: []
    readonly property var scanned: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && e.name)
        .sort((a, b) => a.name.localeCompare(b.name))
    onScannedChanged: settle.restart()
    Timer {
        id: settle
        interval: 100
        onTriggered: {
            if (checker.running)
                return restart();
            checker.command = ["sh", "-c", 'PATH="$PATH:$HOME/.local/bin"; for c; do command -v -- "$c" >/dev/null || printf "%s\\n" "$c"; done', "sh"]
                .concat([...new Set(root.scanned.map(e => e.command[0]).filter(c => c))]);
            checker.running = true;
        }
    }
    // Al desinstalar una app puede quedar su acceso, por ejemplo una copia en la
    // carpeta personal: sin el programa no abre nada, así que no se muestra.
    Process {
        id: checker
        stdout: StdioCollector {
            onStreamFinished: {
                const missing = new Set(text.split("\n"));
                const found = root.scanned.filter(e => !e.command[0] || !missing.has(e.command[0]));
                if (found.length !== root.list.length || found.some((e, i) => e !== root.list[i]))
                    root.list = found;
            }
        }
    }
    readonly property var byId: {
        const map = {};
        for (const e of list)
            map[e.id] = e;
        return map;
    }
    readonly property var searchIndex: list.map(entry => {
        const name = normalize(entry.name);
        const extra = normalize([entry.genericName, entry.comment, ...Array.from(entry.keywords)].join(" "));
        return { entry, name, words: name.split(/[\s\-_.]+/), extra, extraWords: extra.split(/[\s,;]+/) };
    })

    // Sin mayúsculas ni tildes, para que "camara" encuentre "Cámara".
    function normalize(text: string): string {
        return (text || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim();
    }

    function scoreToken(item: var, token: string): int {
        if (item.name === token) return 100;
        if (item.name.startsWith(token)) return 90;
        if (item.words.some(w => w.startsWith(token))) return 75;
        if (item.name.includes(token)) return 60;
        if (item.extraWords.some(w => w.startsWith(token))) return 45;
        if (token.length < 3) return 0;
        if (item.extra.includes(token)) return 30;
        // Letras en orden: "vsc" encuentra "Visual Studio Code".
        let at = -1;
        for (const c of token) {
            at = item.name.indexOf(c, at + 1);
            if (at < 0) return 0;
        }
        return 15;
    }

    function search(query: string, limit: int): var {
        const tokens = normalize(query).split(/\s+/).filter(t => t);
        if (tokens.length === 0)
            return [];
        const hits = [];
        for (const item of searchIndex) {
            const scores = tokens.map(t => scoreToken(item, t));
            if (scores.every(s => s > 0))
                hits.push({ entry: item.entry, name: item.name, score: scores.reduce((a, b) => a + b, 0) });
        }
        hits.sort((a, b) => b.score - a.score || a.name.length - b.name.length || a.name.localeCompare(b.name));
        return hits.slice(0, limit).map(h => h.entry);
    }

    // Filas para una lista: un encabezado por letra y luego filas de `columns` apps.
    function rows(columns: int): var {
        const groups = {};
        for (const e of list) {
            const c = normalize(e.name)[0].toUpperCase();
            const letter = /[A-Z]/.test(c) ? c : "#";
            if (!groups[letter])
                groups[letter] = [];
            groups[letter].push(e);
        }
        const out = [];
        for (const letter of Object.keys(groups).sort()) {
            out.push({ letter, apps: [] });
            for (let i = 0; i < groups[letter].length; i += columns)
                out.push({ letter: "", apps: groups[letter].slice(i, i + columns) });
        }
        return out;
    }
}

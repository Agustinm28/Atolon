pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Disposición de los monitores a través de kscreen-doctor, que aplica todo en
// una sola operación. Se edita `draft`; tras aplicarlo hay que confirmarlo o
// vuelve lo anterior, por si una pantalla queda sin imagen.
Singleton {
    id: root

    property var saved: []
    property var draft: []
    property var previous: null
    property string selected: ""
    property string error: ""
    property int seconds: 0
    readonly property bool confirming: seconds > 0
    readonly property bool busy: reader.running || writer.running || settle.running
    readonly property bool dirty: changes(saved, draft).length > 0
    readonly property var output: draft.find(o => o.name === selected) ?? null

    // Pasos de la tarea en curso: qué se pidió, para comprobar que se cumplió.
    property var expected: null

    readonly property var rotations: [
        { value: 1, text: I18n.tr("Horizontal"), arg: "none" },
        { value: 2, text: I18n.tr("Vertical, a la izquierda"), arg: "left" },
        { value: 8, text: I18n.tr("Vertical, a la derecha"), arg: "right" },
        { value: 4, text: I18n.tr("Invertida"), arg: "inverted" }
    ]
    readonly property var vrrPolicies: [
        { value: 2, text: I18n.tr("Automática"), arg: "automatic" },
        { value: 1, text: I18n.tr("Siempre"), arg: "always" },
        { value: 0, text: I18n.tr("Nunca"), arg: "never" }
    ]

    function reload(): void {
        if (!reader.running && !writer.running && !confirming)
            reader.running = true;
    }
    function parse(text: string): var {
        return JSON.parse(text).outputs.filter(o => o.connected).map(o => ({
            id: o.id, name: o.name, enabled: o.enabled, mode: o.currentModeId, preferred: o.preferredModes?.[0] ?? "",
            modes: o.modes.map(m => ({ id: m.id, width: m.size.width, height: m.size.height, rate: m.refreshRate })),
            x: o.pos.x, y: o.pos.y, scale: o.scale, rotation: o.rotation, priority: o.priority,
            vrr: o.vrrPolicy, hdr: o.hdr, wcg: o.wcg, mirror: o.replicationSource || 0
        })).sort((a, b) => a.id - b.id);
    }
    function label(name: string): string {
        const model = Quickshell.screens.find(s => s.name === name)?.model;
        return model ? model + " (" + name + ")" : name;
    }

    // --- Geometría ---

    function modeOf(o: var): var {
        return o.modes.find(m => m.id === o.mode) ?? o.modes.find(m => m.id === o.preferred) ?? o.modes[0] ?? { id: "", width: 1920, height: 1080, rate: 60 };
    }
    // Tamaño en el escritorio, con la escala y la rotación aplicadas.
    function sizeOf(o: var): size {
        const mode = modeOf(o);
        const turned = [2, 8, 32, 128].includes(o.rotation);
        return Qt.size(Math.round((turned ? mode.height : mode.width) / o.scale), Math.round((turned ? mode.width : mode.height) / o.scale));
    }
    function placed(list: var): var {
        return list.filter(o => o.enabled && !o.mirror);
    }
    function overlaps(a: var, b: var): bool {
        const s = sizeOf(a), t = sizeOf(b);
        return a.x < b.x + t.width && b.x < a.x + s.width && a.y < b.y + t.height && b.y < a.y + s.height;
    }
    // Comparten parte de un borde, así que el puntero puede pasar de uno a otro.
    function touches(a: var, b: var): bool {
        const s = sizeOf(a), t = sizeOf(b);
        const spanX = Math.min(a.x + s.width, b.x + t.width) - Math.max(a.x, b.x);
        const spanY = Math.min(a.y + s.height, b.y + t.height) - Math.max(a.y, b.y);
        return (spanX === 0 && spanY > 0) || (spanY === 0 && spanX > 0);
    }
    function connected(list: var): bool {
        if (list.length < 2)
            return true;
        const seen = [list[0]];
        for (let i = 0; i < seen.length; i++)
            seen.push(...list.filter(o => !seen.includes(o) && touches(seen[i], o)));
        return seen.length === list.length;
    }
    // Lugar válido más cercano a (x, y) para un monitor, pegado a los demás.
    function nearest(o: var, others: var, x: real, y: real): var {
        const s = sizeOf(o);
        const align = (at, start, extent, size) => {
            const snap = [start, start + extent - size, start + Math.round((extent - size) / 2)].find(v => Math.abs(v - at) < 60);
            // Al menos un tramo del borde queda en común.
            return snap ?? Math.round(Math.max(start - size + 100, Math.min(start + extent - 100, at)));
        };
        const spots = [];
        for (const other of others) {
            const t = sizeOf(other);
            const ax = align(x, other.x, t.width, s.width), ay = align(y, other.y, t.height, s.height);
            spots.push({ x: other.x - s.width, y: ay }, { x: other.x + t.width, y: ay }, { x: ax, y: other.y - s.height }, { x: ax, y: other.y + t.height });
        }
        return spots.map(p => Object.assign({}, o, p))
            .filter(p => !others.some(other => overlaps(p, other)) && connected(others.concat([p])))
            .sort((a, b) => Math.hypot(a.x - x, a.y - y) - Math.hypot(b.x - x, b.y - y))[0] ?? null;
    }
    // Reacomoda lo que quedó superpuesto o suelto y lleva el origen a 0,0.
    function tidy(list: var): var {
        const all = placed(list);
        if (all.length === 0)
            return list;
        const done = [all.find(o => o.priority === 1) ?? all[0]];
        const rest = all.filter(o => o !== done[0]);
        while (rest.length > 0) {
            const at = Math.max(0, rest.findIndex(o => done.some(d => touches(d, o)) && !done.some(d => overlaps(d, o))));
            const next = rest.splice(at, 1)[0];
            const fits = done.some(d => touches(d, next)) && !done.some(d => overlaps(d, next));
            done.push(fits ? next : nearest(next, done, next.x, next.y) ?? next);
        }
        const left = Math.min(...done.map(o => o.x)), top = Math.min(...done.map(o => o.y));
        return list.map(o => {
            const found = done.find(d => d.name === o.name);
            return found ? Object.assign({}, found, { x: found.x - left, y: found.y - top }) : o;
        });
    }

    // --- Edición ---

    function edit(name: string, values: var): void {
        const before = draft.find(o => o.name === name);
        const after = Object.assign({}, before, values);
        const old = sizeOf(before), now = sizeOf(after);
        // Los que estaban a la derecha o debajo acompañan el cambio de tamaño.
        draft = tidy(draft.map(o => o.name === name ? after : Object.assign({}, o, {
            x: o.x >= before.x + old.width ? o.x + now.width - old.width : o.x,
            y: o.y >= before.y + old.height ? o.y + now.height - old.height : o.y
        })));
    }
    function move(name: string, x: real, y: real): void {
        const item = draft.find(o => o.name === name);
        const spot = nearest(item, placed(draft).filter(o => o.name !== name), x, y);
        if (spot)
            draft = tidy(draft.map(o => o.name === name ? spot : o));
    }
    // La prioridad 1 es la pantalla principal; las apagadas no tienen.
    function rank(list: var, first: string): var {
        const order = list.filter(o => o.enabled).sort((a, b) => (b.name === first) - (a.name === first) || (a.priority || 99) - (b.priority || 99)).map(o => o.name);
        return list.map(o => Object.assign({}, o, { priority: order.indexOf(o.name) + 1 }));
    }
    function setPrimary(name: string): void {
        draft = rank(draft, name);
    }
    function setEnabled(name: string, on: bool): void {
        if (!on && draft.filter(o => o.enabled).length < 2)
            return;
        const right = Math.max(0, ...placed(draft).map(o => o.x + sizeOf(o).width));
        draft = tidy(rank(draft.map(o => o.name !== name ? o : Object.assign({}, o, { enabled: on, mode: modeOf(o).id }, on ? { x: right, y: 0 } : {})), ""));
    }
    function setResolution(name: string, width: int, height: int): void {
        const item = draft.find(o => o.name === name);
        const rate = modeOf(item).rate;
        const mode = item.modes.filter(m => m.width === width && m.height === height).sort((a, b) => Math.abs(a.rate - rate) - Math.abs(b.rate - rate))[0];
        edit(name, { mode: mode.id });
    }
    function resolutions(o: var): var {
        const found = [];
        const best = o.modes.find(m => m.id === o.preferred);
        for (const m of o.modes.slice().sort((a, b) => b.width * b.height - a.width * a.height || b.width - a.width)) {
            const value = m.width + "x" + m.height;
            if (!found.some(f => f.value === value))
                found.push({ value, text: m.width + " × " + m.height, note: best && best.width === m.width && best.height === m.height ? I18n.tr("Recomendada") : "" });
        }
        return found;
    }
    function rates(o: var): var {
        const mode = modeOf(o);
        const found = [];
        // El modo en uso va primero para que no lo reemplace un duplicado.
        for (const m of [mode].concat(o.modes)) {
            const text = Math.round(m.rate * 100) / 100 + " Hz";
            if (m.width === mode.width && m.height === mode.height && !found.some(f => f.text === text))
                found.push({ value: m.id, text, rate: m.rate });
        }
        return found.sort((a, b) => b.rate - a.rate);
    }
    function discard(): void {
        draft = saved;
        error = "";
    }

    // --- Aplicación ---

    function changes(from: var, to: var): var {
        const args = [];
        const moved = to.some(o => {
            const old = from.find(f => f.name === o.name);
            return old && o.enabled && !o.mirror && (old.x !== o.x || old.y !== o.y || !old.enabled);
        });
        for (const o of to) {
            const old = from.find(f => f.name === o.name);
            const add = (key, value) => args.push("output." + o.name + "." + key + (value === undefined ? "" : "." + value));
            if (!old)
                continue;
            if (old.enabled !== o.enabled)
                add(o.enabled ? "enable" : "disable");
            if (!o.enabled)
                continue;
            if (old.mode !== o.mode)
                add("mode", o.mode);
            if (old.scale !== o.scale)
                add("scale", o.scale);
            if (old.rotation !== o.rotation)
                add("rotation", rotations.find(r => r.value === o.rotation)?.arg ?? "none");
            if (moved && !o.mirror)
                add("position", o.x + "," + o.y);
            if (old.vrr !== o.vrr)
                add("vrrpolicy", vrrPolicies.find(v => v.value === o.vrr).arg);
            if (old.hdr !== o.hdr)
                add("hdr", o.hdr ? "enable" : "disable");
            if (old.wcg !== o.wcg)
                add("wcg", o.wcg ? "enable" : "disable");
        }
        // Cada prioridad desplaza a las demás: se asignan en orden.
        if (to.some(o => o.enabled && from.find(f => f.name === o.name)?.priority !== o.priority))
            for (const o of to.filter(t => t.enabled).sort((a, b) => a.priority - b.priority))
                args.push("output." + o.name + ".priority." + o.priority);
        return args;
    }
    function apply(): void {
        if (!dirty || busy)
            return;
        previous = saved;
        run(changes(saved, draft), draft);
    }
    function run(args: var, target: var): void {
        error = "";
        expected = target;
        writer.command = ["kscreen-doctor"].concat(args);
        writer.running = true;
    }
    function keep(): void {
        seconds = 0;
        previous = null;
    }
    // Sirve también al cerrar la ventana: no depende de que siga abierta.
    function revert(): void {
        if (!previous)
            return;
        // Si todavía se está aplicando, lo que hay que deshacer es el borrador.
        const args = changes(confirming ? saved : draft, previous);
        seconds = 0;
        const target = previous;
        previous = null;
        if (args.length > 0) {
            Quickshell.execDetached(["kscreen-doctor"].concat(args));
            expected = target;
            settle.restart();
        }
    }

    Timer { interval: 1000; repeat: true; running: root.confirming; onTriggered: root.seconds > 1 ? root.seconds-- : root.revert() }
    // KWin termina de acomodar las pantallas un momento después.
    Timer { id: settle; interval: 700; onTriggered: reader.running = true }

    Process {
        id: writer
        stderr: StdioCollector { id: problems }
        onExited: code => {
            if (code !== 0)
                root.error = problems.text.trim().split("\n").pop() || I18n.tr("kscreen-doctor terminó con el código ") + code;
            settle.restart();
        }
    }
    Process {
        id: reader
        command: ["kscreen-doctor", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list;
                try {
                    list = root.parse(text);
                } catch (e) {
                    root.error = I18n.tr("No se pudo leer la configuración de las pantallas");
                    return;
                }
                const wanted = root.expected;
                const keepDraft = !wanted && root.dirty;
                root.expected = null;
                root.saved = list;
                if (!keepDraft || root.draft.length !== list.length)
                    root.draft = list;
                if (!list.some(o => o.name === root.selected))
                    root.selected = (list.find(o => o.priority === 1) ?? list[0])?.name ?? "";
                if (!wanted || !root.previous)
                    return;
                if (root.changes(root.previous, list).length > 0)
                    root.seconds = 15;
                else
                    root.previous = null;
                if (!root.error && root.changes(list, wanted).length > 0)
                    root.error = I18n.tr("Algunos cambios no se pudieron aplicar");
            }
        }
    }
    // Se conectó o se quitó un monitor, o algo cambió desde afuera.
    Connections {
        target: Quickshell
        function onScreensChanged() { if (root.saved.length > 0 && !root.busy) settle.restart(); }
    }
}

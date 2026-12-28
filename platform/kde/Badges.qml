pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.taskmanager as TM
import qs.config
import qs.services

// Mensajes sin leer y progreso de cada app, para su ícono en la barra.
Singleton {
    id: root

    // Lo que las apps publican con la señal LauncherEntry: { app: { count, progress } }
    property var published: ({})
    property var windows: []
    // Última vez que cada app estuvo al frente.
    property var seen: ({})

    function key(id: string): string { return (id || "").replace(/^application:\/\//, "").replace(/\.desktop$/, "").toLowerCase(); }
    function entryOf(id: string): var { return Apps.list.find(e => key(e.id) === id) ?? null; }
    // En otras apps, un número en el título o una notificación no son mensajes.
    function talks(id: string): bool {
        const kinds = Array.from(entryOf(id)?.categories ?? []);
        return ["InstantMessaging", "Chat", "Email", "VideoConference", "Telephony"].some(k => kinds.includes(k));
    }

    function jobsOf(id: string): var { return Jobs.all.filter(j => (j.running || j.paused) && key(j.entry) === id); }

    function count(app: string): int {
        const id = key(app);
        if (!Config.tasks.badges || !id)
            return 0;
        // Plasma publica como número la cantidad de copias en curso.
        if (published[id]?.count !== undefined && jobsOf(id).length === 0)
            return published[id].count;
        const web = /^(chrome|chromium|brave|msedge|vivaldi)-/.test(id);
        const talking = talks(id);
        if (!web && !talking)
            return 0;
        // «(3) Discord»
        const own = windows.filter(w => w.app === id);
        const title = Math.max(0, ...own.map(w => Number(/^\((\d+)\+?\)/.exec(w.title)?.[1] ?? 0)));
        if (title > 0 || !talking || own.some(w => w.active))
            return title;
        const name = entryOf(id)?.name;
        return Notifications.all.filter(n => !n.lastGeneration && !n.transient
            && (n.desktopEntry ? key(n.desktopEntry) === id : n.appName === name)
            && !(Notifications.times[n.id] < (seen[id] ?? 0))).length;
    }
    // De 0 a 1, o -1 si no hay nada en curso.
    function progress(app: string): real {
        const id = key(app);
        if (!Config.tasks.progress || !id)
            return -1;
        const jobs = jobsOf(id);
        if (jobs.length > 0)
            return jobs.reduce((sum, j) => sum + j.percentage, 0) / jobs.length / 100;
        return published[id]?.progress ?? -1;
    }

    function update(line: string): void {
        let uri, data;
        try {
            [uri, data] = JSON.parse(line).payload.data;
        } catch (e) {
            return;
        }
        const id = key(uri);
        const old = published[id]?.raw ?? {};
        const raw = Object.assign({}, old);
        for (const name in data)
            raw[name] = data[name].data;
        const next = { raw };
        // Cada señal trae solo lo que cambió.
        if (raw["count-visible"] !== undefined || raw.count !== undefined)
            next.count = raw["count-visible"] ? Math.max(0, raw.count ?? 0) : 0;
        if (raw["progress-visible"])
            next.progress = Math.max(0, Math.min(1, raw.progress ?? 0));
        published = Object.assign({}, published, { [id]: next });
    }

    Process {
        id: listener
        running: Config.tasks.badges || Config.tasks.progress
        command: ["busctl", "--user", "--json=short", "--match=type='signal',interface='com.canonical.Unity.LauncherEntry',member='Update'", "monitor"]
        stdout: SplitParser { onRead: line => root.update(line) }
    }

    Instantiator {
        model: TM.TasksModel { groupMode: TM.TasksModel.GroupDisabled }
        onObjectAdded: (index, w) => root.windows = root.windows.concat([w])
        onObjectRemoved: (index, w) => {
            root.windows = root.windows.filter(o => o !== w);
            // Al cerrarse la app, lo que había publicado ya no vale.
            if (root.published[w.app] && !root.windows.some(o => o.app === w.app)) {
                const rest = Object.assign({}, root.published);
                delete rest[w.app];
                root.published = rest;
            }
        }

        QtObject {
            required property var model
            readonly property string app: root.key(model.AppId ?? "")
            readonly property string id: String(model.WinIdList?.[0] ?? "")
            readonly property string title: model.display ?? ""
            readonly property bool active: model.IsActive === true
            onActiveChanged: root.seen = Object.assign({}, root.seen, { [app]: new Date() })
        }
    }
}

pragma Singleton
import QtQuick
import Quickshell
import qs.config

// Fijados del menú. Cada elemento es el id de una app o una carpeta
// { name, apps: [ids] }. Siempre se reasigna la lista para que se guarde.
Singleton {
    id: root

    readonly property var items: Array.from(Config.menu.pinned ?? [])
    // Lo que se puede mostrar; `index` apunta a la posición real en `items`,
    // porque las apps desinstaladas se ocultan sin perder su lugar.
    readonly property var shown: items.map((item, index) => {
        if (typeof item === "string")
            return { index, entry: Apps.byId[item] ?? null, folder: null, apps: [] };
        const apps = (item.apps ?? []).map(id => Apps.byId[id]).filter(e => e);
        return { index, entry: null, folder: item, apps };
    }).filter(i => i.entry || i.apps.length > 0)

    function save(list: var): void {
        // Una carpeta vacía desaparece y una con una sola app vuelve a ser app.
        Config.menu.pinned = list
            .filter(i => typeof i === "string" || i.apps.length > 0)
            .map(i => typeof i !== "string" && i.apps.length === 1 ? i.apps[0] : i);
    }
    function copy(): var {
        return JSON.parse(JSON.stringify(items));
    }
    function has(id: string): bool {
        return items.some(i => typeof i === "string" ? i === id : (i.apps ?? []).includes(id));
    }
    function pin(id: string): void {
        if (!has(id))
            save(copy().concat([id]));
    }
    function unpin(id: string): void {
        save(copy().filter(i => i !== id).map(i => typeof i === "string" ? i
            : Object.assign(i, { apps: i.apps.filter(a => a !== id) })));
    }
    // `to` es la posición de inserción contada antes de sacar el elemento.
    function move(from: int, to: int): void {
        const list = copy();
        const [item] = list.splice(from, 1);
        list.splice(to > from ? to - 1 : to, 0, item);
        save(list);
    }
    function merge(from: int, into: int): void {
        const list = copy();
        if (from === into || typeof list[from] !== "string")
            return;
        if (typeof list[into] === "string")
            list[into] = { name: I18n.tr("Carpeta"), apps: [list[into], list[from]] };
        else
            list[into].apps.push(list[from]);
        list.splice(from, 1);
        save(list);
    }
    function takeOut(folder: int, id: string): void {
        const list = copy();
        list[folder].apps = list[folder].apps.filter(a => a !== id);
        list.splice(folder + 1, 0, id);
        save(list);
    }
    // Ubica una app de la carpeta antes de otra, o al final si no se indica.
    function moveInside(folder: int, id: string, before: string): void {
        const list = copy();
        const apps = list[folder].apps.filter(a => a !== id);
        const at = apps.indexOf(before);
        apps.splice(at < 0 ? apps.length : at, 0, id);
        list[folder].apps = apps;
        save(list);
    }
    function rename(folder: int, name: string): void {
        const list = copy();
        if (typeof list[folder] !== "object" || !name.trim() || list[folder].name === name.trim())
            return;
        list[folder].name = name.trim();
        save(list);
    }
    function isOnBar(id: string): bool {
        return Array.from(Config.tasks.launchers).includes("applications:" + id + ".desktop");
    }
    function setOnBar(id: string, on: bool): void {
        const url = "applications:" + id + ".desktop";
        const rest = Array.from(Config.tasks.launchers).filter(l => l !== url);
        Config.tasks.launchers = on ? rest.concat([url]) : rest;
    }
}

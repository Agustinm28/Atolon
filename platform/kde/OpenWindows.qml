pragma Singleton
import QtQuick
import Quickshell
import org.kde.taskmanager as TM

// Minimiza todas las ventanas y las devuelve. El modo «mostrar el escritorio» de KWin
// solo las esconde: al abrir una app vuelven todas.
Singleton {
    id: root

    // Las que minimizó toggle(), y cuál tenía el foco. Una que ya estaba minimizada
    // queda como estaba.
    PersistentProperties {
        id: memory
        reloadableId: "openWindows"
        property var hidden: []
        property string active: ""
    }

    TM.TasksModel {
        id: tasks
        groupMode: TM.TasksModel.GroupDisabled
        filterByVirtualDesktop: true
        virtualDesktop: desktops.currentDesktop
        filterByActivity: true
        activity: activities.currentActivity
    }
    TM.VirtualDesktopInfo { id: desktops }
    TM.ActivityInfo { id: activities }

    function list(): var {
        const found = [];
        for (let i = 0; i < tasks.count; i++) {
            const index = tasks.makeModelIndex(i);
            const id = String(tasks.data(index, TM.AbstractTasksModel.WinIdList)?.[0] ?? "");
            if (id && tasks.data(index, TM.AbstractTasksModel.IsWindow))
                found.push({
                    index: index,
                    id: id,
                    active: tasks.data(index, TM.AbstractTasksModel.IsActive) === true,
                    minimized: tasks.data(index, TM.AbstractTasksModel.IsMinimized) === true,
                    minimizable: tasks.data(index, TM.AbstractTasksModel.IsMinimizable) === true
                });
        }
        return found;
    }

    // Con alguna ventana a la vista, minimiza todas; si no queda ninguna, las devuelve.
    function toggle(): void {
        const windows = list();
        const shown = windows.filter(w => !w.minimized && w.minimizable);
        if (shown.length > 0) {
            // La activa al final: si no, el foco pasa por cada una de las otras.
            shown.sort((a, b) => a.active - b.active);
            // Las de una vez anterior que siguen minimizadas también vuelven.
            const ids = shown.map(w => w.id);
            const open = windows.filter(w => !w.minimized).map(w => w.id);
            memory.hidden = memory.hidden.filter(id => !open.includes(id)).concat(ids);
            memory.active = shown[shown.length - 1].id;
            for (const w of shown)
                tasks.requestToggleMinimized(w.index);
            return;
        }
        const back = windows.filter(w => w.minimized && memory.hidden.includes(w.id));
        for (const w of back)
            tasks.requestToggleMinimized(w.index);
        const last = back.find(w => w.id === memory.active);
        if (last)
            tasks.requestActivate(last.index);
        // Las de otro escritorio virtual esperan a que se use ahí.
        const ids = back.map(w => w.id);
        memory.hidden = memory.hidden.filter(id => !ids.includes(id));
    }
}

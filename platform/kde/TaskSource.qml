import QtQuick
import org.kde.taskmanager as TM
import qs.config

// Ventanas y lanzadores de KWin. Es el único archivo que conoce la API de
// tareas de KDE: portar Atolon a otro compositor implica reemplazar esta carpeta.
TM.TasksModel {
    id: root

    required property rect screenRect

    function indexOf(row: int, child: int): var {
        return child < 0 ? makeModelIndex(row) : makeModelIndex(row, child);
    }
    function activate(row: int, child: int): void { requestActivate(indexOf(row, child)); }
    function toggleMinimized(row: int, child: int): void { requestToggleMinimized(indexOf(row, child)); }
    function newInstance(row: int): void { requestNewInstance(indexOf(row, -1)); }
    function close(row: int, child: int): void { requestClose(indexOf(row, child)); }
    function isPinned(url: var): bool { return launcherPosition(url) !== -1; }
    function setPinned(url: var, pinned: bool): void {
        if (pinned)
            requestAddLauncher(url);
        else
            requestRemoveLauncher(url);
    }
    function windowTitles(row: int, count: int): var {
        const titles = [];
        for (let i = 0; i < count; i++)
            titles.push(data(indexOf(row, i), Qt.DisplayRole) ?? "");
        return titles;
    }
    // El orden de las fijadas se guarda recién con saveOrder().
    function reorder(row: int, to: int): void { move(row, to); }
    function saveOrder(): void { syncLaunchers(); }
    // Le indica a KWin hacia dónde animar la ventana al minimizarla.
    function publishGeometry(row: int, item: Item): void {
        const p = item.mapToGlobal(0, 0);
        requestPublishDelegateGeometry(indexOf(row, -1), Qt.rect(p.x, p.y, item.width, item.height), item);
    }
    function syncFromConfig(): void {
        const wanted = Array.from(Config.tasks.launchers);
        if (JSON.stringify(wanted) !== JSON.stringify(Array.from(launcherList)))
            launcherList = wanted;
    }

    sortMode: TM.TasksModel.SortManual
    groupMode: TM.TasksModel.GroupApplications
    groupInline: false
    launchInPlace: true
    separateLaunchers: false
    hideActivatedLaunchers: true
    filterByVirtualDesktop: Config.tasks.onlyCurrentDesktop
    virtualDesktop: desktops.currentDesktop
    filterByActivity: true
    activity: activities.currentActivity
    filterByScreen: Config.tasks.onlyCurrentScreen
    screenGeometry: screenRect

    Component.onCompleted: {
        syncFromConfig();
        launcherListChanged.connect(() => {
            const current = Array.from(launcherList);
            if (JSON.stringify(current) !== JSON.stringify(Array.from(Config.tasks.launchers)))
                Config.tasks.launchers = current;
        });
    }

    readonly property var _desktops: TM.VirtualDesktopInfo { id: desktops }
    readonly property var _activities: TM.ActivityInfo { id: activities }
    readonly property var _config: Connections {
        target: Config.tasks
        function onLaunchersChanged() { root.syncFromConfig(); }
    }
}

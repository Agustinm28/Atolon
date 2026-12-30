import QtQuick
import org.kde.taskmanager as TM
import qs.config
import qs.services

// Ventanas y lanzadores de KWin. Es el único archivo que conoce la API de
// tareas de KDE: portar Atolon a otro compositor implica reemplazar esta carpeta.
TM.TasksModel {
    id: root

    required property rect screenRect
    required property string screenName

    function indexOf(row: int, child: int): var {
        return child < 0 ? makeModelIndex(row) : makeModelIndex(row, child);
    }
    function activate(row: int, child: int): void { requestActivate(indexOf(row, child)); }
    function toggleMinimized(row: int, child: int): void { requestToggleMinimized(indexOf(row, child)); }
    function newInstance(row: int): void { requestNewInstance(indexOf(row, -1)); }
    // Abre los archivos con la app, esté abierta o no.
    function openUrls(row: int, urls: var): void { requestOpenUrls(indexOf(row, -1), urls); }
    function close(row: int, child: int): void { requestClose(indexOf(row, child)); }
    function isPinned(url: var): bool { return launcherPosition(url) !== -1; }
    function setPinned(url: var, pinned: bool): void {
        const now = keys();
        if (pinned)
            requestAddLauncher(url);
        else
            requestRemoveLauncher(url);
        // Una recién fijada pasa al final de las otras: vuelve al lugar donde se veía.
        Qt.callLater(() => {
            arrange(now);
            saveOrder();
        });
    }
    function windowTitles(row: int, count: int): var {
        const titles = [];
        for (let i = 0; i < count; i++)
            titles.push(data(indexOf(row, i), Qt.DisplayRole) ?? "");
        return titles;
    }
    // El orden se guarda, y pasa a los demás monitores, recién con saveOrder().
    function reorder(row: int, to: int): void { move(row, to); }
    function saveOrder(): void {
        const now = keys();
        syncLaunchers();
        TaskOrder.save(screenName, now);
        TaskOrder.arranged(screenName, now);
    }
    function keys(): var {
        const found = [];
        for (let i = 0; i < count; i++)
            found.push(String(data(makeModelIndex(i), TM.AbstractTasksModel.LauncherUrlWithoutIcon) ?? ""));
        return found;
    }
    // Ordena lo que figura en `wanted`; lo demás no se mueve de su lugar.
    function arrange(wanted: var): void {
        const now = keys();
        const known = wanted.filter((key, i) => key && now.includes(key) && wanted.indexOf(key) === i);
        let next = 0;
        const target = now.map((key, i) => known.includes(key) && now.indexOf(key) === i ? known[next++] : key);
        for (let i = 0; i < target.length; i++) {
            const from = now.indexOf(target[i], i);
            if (from > i) {
                move(from, i);
                now.splice(i, 0, now.splice(from, 1)[0]);
            }
        }
    }
    // Las fijadas mandan: si se cambiaron por otro lado, lo guardado ya no sirve.
    function agrees(wanted: var): bool {
        const places = wanted.map(key => launcherPosition(key)).filter(at => at >= 0);
        return places.every((at, i) => i === 0 || at > places[i - 1]);
    }

    // Al iniciar, las ventanas llegan de a poco; después solo se toma nota.
    property bool starting: true
    readonly property var _start: Timer { running: true; interval: 2500; onTriggered: { root.starting = false; root.note(); } }
    readonly property var _settle: Timer { id: settle; interval: 400; onTriggered: root.note() }
    function note(): void {
        if (!starting)
            TaskOrder.save(screenName, keys());
    }
    function changed(): void {
        if (!starting) {
            settle.restart();
            return;
        }
        const before = TaskOrder.saved(screenName);
        if (before.length > 0 && agrees(before))
            arrange(before);
    }
    onCountChanged: Qt.callLater(changed)
    readonly property var _order: Connections {
        target: TaskOrder
        function onArranged(screen: string, keys: var): void {
            if (screen === root.screenName)
                return;
            root.arrange(keys);
            settle.restart();
        }
    }
    // Le indica a KWin hacia dónde animar la ventana al minimizarla.
    function publishGeometry(row: int, item: Item): void {
        const p = item.mapToGlobal(0, 0);
        requestPublishDelegateGeometry(indexOf(row, -1), Qt.rect(p.x, p.y, item.width, item.height), item);
    }
    function syncFromConfig(): void {
        const wanted = Array.from(Config.tasks.launchers);
        if (JSON.stringify(wanted) !== JSON.stringify(Array.from(launcherList)))
            launcherList = wanted;
        // El modelo recuerda posiciones, no apps: al cambiar la lista se le mezclan.
        arrange(keys().filter(isPinned).sort((a, b) => launcherPosition(a) - launcherPosition(b)));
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

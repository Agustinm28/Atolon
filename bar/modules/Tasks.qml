import QtQuick
import Quickshell
import qs.bar
import qs.components
import qs.config
import qs.services
import qs.platform.kde

ListView {
    id: root

    required property var bar
    property real maxExtent: 10000
    property real before: BarMetrics.gap / 2
    property real after: BarMetrics.gap / 2
    // Del borde de la lista a los botones, a través de la barra.
    property real inset: 0

    readonly property real natural: count * bar.cell + Math.max(0, count - 1) * spacing

    implicitWidth: bar.vertical ? bar.cell : Math.min(natural, maxExtent)
    implicitHeight: bar.vertical ? Math.min(natural, maxExtent) : bar.cell
    orientation: bar.vertical ? ListView.Vertical : ListView.Horizontal
    spacing: BarMetrics.gap
    clip: natural > maxExtent
    interactive: natural > maxExtent
    boundsBehavior: Flickable.StopAtBounds

    model: TaskSource {
        id: source
        screenName: root.bar.screenName
        screenRect: Qt.rect(root.bar.screen.x, root.bar.screen.y, root.bar.screen.width, root.bar.screen.height)
    }

    // Ventana o grupo que muestra sus miniaturas, uno a la vez.
    property var previewed: null
    readonly property bool busy: ShellState.popup !== null || ShellState.menuScreen !== "" || ShellState.clipboardScreen !== "" || ShellState.tilesScreen !== ""
    function closePreviews(): void {
        // KWin descarta el siguiente popup si este no se oculta antes.
        const popup = previewed?.previews;
        if (popup)
            popup.open = false;
        previewed = null;
    }
    onBusyChanged: if (busy) closePreviews()
    // Da tiempo a pasar del ícono a las miniaturas.
    Timer {
        interval: 300
        running: root.previewed !== null && !root.previewed.hovered && !root.previewed.carried && !(root.previewed.previews?.hovered ?? false) && !(root.previewed.previews?.carried ?? false)
        onTriggered: root.closePreviews()
    }

    Binding {
        target: root.bar
        property: "attention"
        value: source.anyTaskDemandsAttention
    }

    // Los demás le hacen lugar al que se arrastra.
    moveDisplaced: Transition {
        NumberAnimation { properties: "x,y"; duration: Theme.animation; easing.type: Easing.OutCubic }
    }

    delegate: BarButton {
        id: task

        bar: root.bar
        before: index === 0 ? root.before : BarMetrics.gap / 2
        after: index === root.count - 1 ? root.after : BarMetrics.gap / 2
        // La lista deja su otra coordenada en cero.
        transform: Translate { x: root.bar.vertical ? root.inset : 0; y: root.bar.vertical ? 0 : root.inset }

        required property int index
        required property var model
        readonly property bool running: !model.IsLauncher && !model.IsStartup
        readonly property bool group: model.IsGroupParent === true

        width: root.bar.cell
        height: root.bar.cell
        highlighted: running && model.IsActive
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

        // Arrastre a lo largo de la barra: el botón ocupa el lugar donde quedaría y el
        // ícono sigue al puntero.
        property bool moving: false
        property real grab: 0
        property real at: 0
        property real shift: 0
        readonly property real start: root.bar.vertical ? y : x
        function follow(): void {
            const p = mapToItem(root.contentItem, pointer.x, pointer.y);
            const step = root.bar.cell + root.spacing;
            at = root.bar.vertical ? p.y : p.x;
            // Cambia de lugar cuando el ícono pasa la mitad del vecino, no con el puntero:
            // un clic con la mano en movimiento no alcanza a correrlo.
            const to = Math.max(0, Math.min(root.count - 1, Math.round((at - grab) / step)));
            if (to !== index) {
                source.reorder(index, to);
                root.positionViewAtIndex(index, ListView.Contain);
            }
            place();
        }
        function place(): void {
            const last = (root.count - 1) * (root.bar.cell + root.spacing);
            shift = Math.max(0, Math.min(last, at - grab)) - start;
        }
        function settle(): void {
            if (!moving)
                return;
            moving = false;
            back.start();
            source.saveOrder();
        }
        z: moving || back.running ? 1 : 0
        dragTarget: root.count > 1 ? handle : null
        onDraggingChanged: if (dragging) {
            tipBlocked = true;
            root.closePreviews();
            ShellState.closeAll();
            back.stop();
            grab = root.bar.vertical ? pressedAt.y : pressedAt.x;
            moving = true;
            follow();
        }
        onPointerChanged: if (moving) follow()
        onStartChanged: if (moving) place()
        onDropped: settle()
        onDragCanceled: settle()
        Item { id: handle }
        NumberAnimation { id: back; target: task; property: "shift"; to: 0; duration: Theme.animation; easing.type: Easing.OutCubic }

        // El tooltip debe cerrarse antes de abrir otro popup: KWin descarta un popup
        // con foco si no es el último de la pila.
        property bool tipBlocked: false
        onHoveredChanged: if (!hovered) tipBlocked = false

        readonly property bool previewable: Config.tasks.previews && running
        readonly property var previews: previewLoader.item
        onPreviewableChanged: if (!previewable && root.previewed === task) root.closePreviews()
        Component.onDestruction: if (root.previewed === task) root.previewed = null
        function showPreviews(): void {
            if (root.previewed === task)
                return;
            root.closePreviews();
            root.previewed = task;
        }
        Timer {
            // Con otras miniaturas a la vista, cambia enseguida.
            interval: root.previewed ? 80 : 450
            running: task.previewable && task.hovered && !task.tipBlocked && !root.busy && root.previewed !== task
            onTriggered: task.showPreviews()
        }
        // Un archivo arrastrado desde otra app: al esperar encima trae la ventana, o las
        // miniaturas si hay varias; al soltarlo se abre con esta app.
        carried: drop.containsDrag
        BarDrop {
            id: drop
            anchors.fill: task.hitArea
            bar: root.bar
            takesFiles: true
            onFilesDropped: urls => {
                task.tipBlocked = true;
                root.closePreviews();
                source.openUrls(task.index, urls);
            }
        }
        Timer {
            interval: root.previewed ? 80 : 400
            running: task.carried && task.running && root.previewed !== task
            onTriggered: {
                if (task.group) {
                    task.showPreviews();
                    return;
                }
                root.closePreviews();
                source.activate(task.index, -1);
            }
        }
        LazyLoader {
            id: previewLoader
            active: root.previewed === task
            TaskPreviews {
                bar: root.bar
                target: task
                source: root.model
                row: task.index
                entry: task.model
                onDone: {
                    task.tipBlocked = true;
                    root.closePreviews();
                }
            }
        }

        onClicked: event => {
            tipBlocked = true;
            ShellState.closeAll();
            if (event.button === Qt.LeftButton && group && previewable) {
                showPreviews();
                return;
            }
            root.closePreviews();
            if (event.button === Qt.RightButton) {
                popup.show(true);
            } else if (event.button === Qt.MiddleButton) {
                source.newInstance(index);
            } else if (group) {
                popup.show(false);
            } else {
                if (running)
                    source.publishGeometry(index, task);
                if (running && model.IsActive)
                    source.toggleMinimized(index, -1);
                else
                    source.activate(index, -1);
            }
        }

        // Con muchas ventanas, la que pide atención puede estar fuera de la vista.
        readonly property bool alerting: model.IsDemandingAttention === true
        onAlertingChanged: if (alerting) root.positionViewAtIndex(index, ListView.Contain)
        Loader {
            anchors.fill: parent
            active: task.alerting
            sourceComponent: TaskAlert {}
            transform: Translate { x: root.bar.vertical ? 0 : task.shift; y: root.bar.vertical ? task.shift : 0 }
        }
        AppIcon {
            anchors.centerIn: parent
            width: BarMetrics.icon
            height: width
            source: task.model.decoration
            opacity: task.model.IsStartup ? 0.5 : 1
            transform: Translate { x: root.bar.vertical ? 0 : task.shift; y: root.bar.vertical ? task.shift : 0 }
        }

        // Sobre el ícono, y se mueve con él al arrastrarlo.
        Item {
            id: over
            readonly property int count: Badges.count(task.model.AppId ?? "")
            readonly property real progress: Badges.progress(task.model.AppId ?? "")
            anchors.centerIn: parent
            width: BarMetrics.icon
            height: width
            transform: Translate { x: root.bar.vertical ? 0 : task.shift; y: root.bar.vertical ? task.shift : 0 }

            Rectangle {
                visible: over.progress >= 0
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: -1 }
                height: 6
                radius: 3
                color: Qt.rgba(Theme.popup.r, Theme.popup.g, Theme.popup.b, 1)
                Rectangle {
                    x: 1
                    y: 1
                    height: 4
                    radius: 2
                    width: Math.max(4, (parent.width - 2) * over.progress)
                    color: Theme.accent
                    Behavior on width { NumberAnimation { duration: Theme.animation } }
                }
            }
            Rectangle {
                visible: task.alerting
                x: -5
                y: -5
                width: 15
                height: 15
                radius: height / 2
                color: Theme.attention
                Label { anchors.centerIn: parent; text: "!"; color: "#1b1b1b"; font.pixelSize: 11; font.weight: Font.Bold }
            }
            Rectangle {
                visible: over.count > 0
                x: parent.width - width / 2 - 3
                y: -5
                width: Math.max(height, number.implicitWidth + 8)
                height: 15
                radius: height / 2
                color: Theme.accent
                Label {
                    id: number
                    anchors.centerIn: parent
                    text: over.count > 99 ? "99+" : over.count
                    color: Theme.accentText
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }
            }
        }

        // Ventanas abiertas: un punto por cada una, o una línea que se alarga en la activa.
        Grid {
            id: marks
            readonly property bool vertical: root.bar.vertical
            readonly property bool dots: Theme.indicator !== "line"
            visible: task.running
            rows: vertical ? -1 : 1
            columns: vertical ? 1 : -1
            spacing: 3
            x: !vertical ? (parent.width - width) / 2 : root.bar.position === "left" ? 1 : parent.width - width - 1
            y: vertical ? (parent.height - height) / 2 : root.bar.position === "top" ? 1 : parent.height - height - 1

            Repeater {
                model: marks.dots && task.group ? Math.min(3, Math.max(1, task.model.ChildCount)) : 1
                Rectangle {
                    property real extent: marks.dots ? 4 : task.model.IsActive ? 16 : 6
                    readonly property int thick: marks.dots ? 4 : 3
                    width: marks.vertical ? thick : extent
                    height: marks.vertical ? extent : thick
                    radius: thick / 2
                    color: task.model.IsDemandingAttention ? Theme.attention : task.model.IsActive ? Theme.accent : Theme.textMuted

                    Behavior on extent {
                        NumberAnimation { duration: Theme.animation; easing.type: Easing.OutCubic }
                    }
                }
            }
        }

        Timer {
            id: tipTimer
            interval: 500
            running: task.hovered && !task.previewable && !popup.open
        }

        BarPopup {
            bar: root.bar
            target: task
            holdsBar: false
            open: task.hovered && !task.previewable && !task.tipBlocked && !tipTimer.running && !popup.open

            Label {
                width: Math.min(implicitWidth, 320)
                text: (task.group ? task.model.AppName : task.model.display) || ""
            }
        }

        BarPopup {
            id: popup

            property bool menu: false
            property var entries: []

            function show(asMenu: bool): void {
                menu = asMenu;
                const url = task.model.LauncherUrlWithoutIcon;
                const row = task.index;
                if (!asMenu) {
                    entries = source.windowTitles(row, task.model.ChildCount)
                        .map((title, i) => ({ text: title, run: () => source.activate(row, i) }));
                } else {
                    const pinned = source.isPinned(url);
                    entries = [
                        { text: I18n.tr("Nueva ventana"), run: () => source.newInstance(row) },
                        { text: pinned ? I18n.tr("Desfijar de la barra") : I18n.tr("Fijar a la barra"), run: () => source.setPinned(url, !pinned) }
                    ];
                    if (task.running)
                        entries = entries.concat([{ text: task.group ? I18n.tr("Cerrar todas las ventanas") : I18n.tr("Cerrar ventana"), run: () => source.close(row, -1) }]);
                }
                open = true;
            }

            bar: root.bar
            target: task
            grabFocus: true

            MenuList {
                entries: popup.entries
                onPicked: entry => {
                    popup.open = false;
                    entry.run();
                }
            }
        }
    }
}

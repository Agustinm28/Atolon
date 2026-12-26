import QtQuick
import qs.components
import qs.config
import qs.platform.kde

ListView {
    id: root

    required property var bar
    property real maxExtent: 10000

    readonly property real natural: count * bar.cell + Math.max(0, count - 1) * spacing

    implicitWidth: bar.vertical ? bar.cell : Math.min(natural, maxExtent)
    implicitHeight: bar.vertical ? Math.min(natural, maxExtent) : bar.cell
    orientation: bar.vertical ? ListView.Vertical : ListView.Horizontal
    spacing: Theme.spacing
    clip: natural > maxExtent
    interactive: natural > maxExtent
    boundsBehavior: Flickable.StopAtBounds

    model: TaskSource {
        id: source
        screenRect: Qt.rect(root.bar.screen.x, root.bar.screen.y, root.bar.screen.width, root.bar.screen.height)
    }

    Binding {
        target: root.bar
        property: "attention"
        value: source.anyTaskDemandsAttention
    }

    delegate: Pressable {
        id: task

        required property int index
        required property var model
        readonly property bool running: !model.IsLauncher && !model.IsStartup
        readonly property bool group: model.IsGroupParent === true

        width: root.bar.cell
        height: root.bar.cell
        highlighted: running && model.IsActive
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

        // El tooltip debe cerrarse antes de abrir otro popup: KWin descarta un popup
        // con foco si no es el último de la pila.
        property bool tipBlocked: false
        onHoveredChanged: if (!hovered) tipBlocked = false

        onClicked: event => {
            tipBlocked = true;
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

        AppIcon {
            anchors.centerIn: parent
            width: Theme.iconSize
            height: width
            source: task.model.decoration
            opacity: task.model.IsStartup ? 0.5 : 1
        }

        // Indicador de ventana: corto si está abierta, largo si está activa.
        Rectangle {
            property real extent: task.model.IsActive ? 16 : 6
            readonly property bool vertical: root.bar.vertical
            visible: task.running
            width: vertical ? 3 : extent
            height: vertical ? extent : 3
            radius: 1.5
            x: !vertical ? (parent.width - width) / 2 : root.bar.position === "left" ? 0 : parent.width - width
            y: vertical ? (parent.height - height) / 2 : root.bar.position === "top" ? 0 : parent.height - height
            color: task.model.IsDemandingAttention ? Theme.attention : task.model.IsActive ? Theme.accent : Theme.textMuted

            Behavior on extent {
                NumberAnimation { duration: Theme.animation; easing.type: Easing.OutCubic }
            }
        }

        Timer {
            id: tipTimer
            interval: 500
            running: task.hovered && !popup.open
        }

        BarPopup {
            bar: root.bar
            target: task
            holdsBar: false
            open: task.hovered && !task.tipBlocked && !tipTimer.running && !popup.open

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
                        { text: "Nueva ventana", run: () => source.newInstance(row) },
                        { text: pinned ? "Desfijar de la barra" : "Fijar a la barra", run: () => source.setPinned(url, !pinned) }
                    ];
                    if (task.running)
                        entries = entries.concat([{ text: task.group ? "Cerrar todas las ventanas" : "Cerrar ventana", run: () => source.close(row) }]);
                }
                open = true;
            }

            bar: root.bar
            target: task
            grabFocus: true

            Column {
                Repeater {
                    model: popup.entries

                    Pressable {
                        id: entry
                        required property var modelData
                        width: 240
                        height: 32
                        onClicked: {
                            const run = modelData.run;
                            popup.open = false;
                            run();
                        }

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 10
                            width: parent.width - 20
                            text: entry.modelData.text
                        }
                    }
                }
            }
        }
    }
}

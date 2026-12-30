import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.bar
import qs.bar.modules

// Grupo de módulos (inicio, centro o fin) con fondo propio en modo islas.
Item {
    id: root

    required property var bar
    required property list<string> modules
    property real maxExtent: Infinity
    // Botón del escritorio, después de los módulos.
    property bool desktopButton: false
    readonly property int tail: desktopButton ? 12 : 0

    // Quickshell solo reconoce los imports estáticos: cada módulo se declara aquí.
    readonly property var registry: ({ launcher, search, tasks, tray, clipboard, keyboard, battery, status, clock })
    readonly property bool empty: modules.length === 0 && !desktopButton
    readonly property bool vertical: bar.vertical
    readonly property real natural: empty ? 0 : (vertical ? grid.implicitHeight : grid.implicitWidth) + bar.pad * 2 + tail

    width: vertical ? bar.thickness : natural
    height: vertical ? natural : bar.thickness
    visible: !empty

    Component { id: launcher; Launcher { bar: root.bar } }
    Component { id: search; Search { bar: root.bar } }
    Component { id: tasks; Tasks { bar: root.bar } }
    Component { id: tray; Tray { bar: root.bar } }
    Component { id: clipboard; Clipboard { bar: root.bar } }
    Component { id: keyboard; Keyboard { bar: root.bar } }
    Component { id: battery; Battery { bar: root.bar } }
    Component { id: status; Status { bar: root.bar } }
    Component { id: clock; Clock { bar: root.bar } }

    Surface {
        anchors.fill: parent
        visible: root.bar.mode === "islands"
    }

    Loader {
        active: root.desktopButton
        x: root.vertical ? 0 : root.width - width
        y: root.vertical ? root.height - height : 0
        width: root.vertical ? root.width : root.tail + root.bar.pad
        height: root.vertical ? root.tail + root.bar.pad : root.height
        sourceComponent: DesktopButton { bar: root.bar }
    }

    Grid {
        id: grid
        x: root.vertical ? root.bar.pad : root.bar.px((root.width - root.tail - width) / 2)
        y: root.vertical ? root.bar.px((root.height - root.tail - height) / 2) : root.bar.pad
        // Con columnas de más, Grid suma una separación al final.
        rows: root.vertical ? -1 : 1
        columns: root.vertical ? 1 : -1
        spacing: BarMetrics.gap
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        Repeater {
            id: repeater
            // Al cambiar un módulo, los demás quedan como están.
            model: ScriptModel { values: Array.from(root.modules) }

            Loader {
                id: loader
                required property string modelData

                // Espacio que le queda a un módulo que puede recortarse (las tareas).
                readonly property real available: {
                    let used = root.bar.pad * 2 + BarMetrics.gap * Math.max(0, repeater.count - 1);
                    for (let i = 0; i < repeater.count; i++) {
                        const other = repeater.itemAt(i);
                        if (other && other !== loader)
                            used += root.vertical ? other.height : other.width;
                    }
                    return Math.max(root.bar.cell, root.maxExtent - used);
                }

                sourceComponent: root.registry[modelData] ?? null
                Component.onCompleted: {
                    if (!sourceComponent)
                        console.warn("Módulo desconocido:", modelData);
                }

                Binding {
                    target: loader.item
                    when: loader.item !== null && loader.item.maxExtent !== undefined
                    property: "maxExtent"
                    value: loader.available
                }
            }
        }
    }
}

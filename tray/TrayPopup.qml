import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config

// Menú de un ícono del drawer: flota sobre él y lo deja a la vista.
PopupWindow {
    id: root

    required property var bar
    // Popup del drawer, al que pertenece el ícono.
    required property var drawer
    property Item target: null
    property bool open: false
    property bool pinned: false
    // Hacia dónde se abre y cuánto lugar hay; se calcula al abrirlo.
    property bool up: true
    property real room: 560
    readonly property var item: target?.item ?? null

    signal done
    signal pinToggled(var item)

    function show(icon: Item): void {
        const top = drawer.screenY() + icon.mapToItem(null, 0, 0).y;
        const above = top + icon.height / 2;
        const below = bar.screen.height - above;
        // Cambiar de ícono abre otro menú, que se ubica desde cero.
        open = false;
        target = icon;
        up = above > below;
        room = Math.min(560, (up ? above : below) - 8);
        Qt.callLater(() => open = true);
    }

    visible: open && target !== null
    onClosed: open = false
    color: "transparent"
    grabFocus: true
    implicitWidth: 240 + Theme.padding * 2
    implicitHeight: Math.max(1, room)

    anchor {
        item: root.target
        rect.x: root.target ? root.target.width / 2 : 0
        rect.y: root.target ? root.target.height / 2 : 0
        rect.width: 1
        rect.height: 1
        edges: (root.up ? Edges.Top : Edges.Bottom) | Edges.Left
        gravity: (root.up ? Edges.Top : Edges.Bottom) | Edges.Right
        adjustment: PopupAdjustment.SlideX
    }

    // La ventana mide el máximo y solo cambia el panel, como en BarPopup.
    mask: Region { item: panel }
    BackgroundEffect.blurRegion: Region {
        x: panel.x
        y: panel.y
        width: Theme.blur ? panel.width : 0
        height: Theme.blur ? panel.height : 0
        radius: Theme.radius
    }

    Surface {
        id: panel
        color: Qt.rgba(Theme.popup.r, Theme.popup.g, Theme.popup.b, Math.max(0.97, Theme.popup.a))
        width: parent.width
        height: Math.max(1, (loader.item?.height ?? 0) + Theme.padding * 2)
        y: root.up ? parent.height - height : 0

        Loader {
            id: loader
            x: Theme.padding
            y: Theme.padding
            active: root.visible && root.item !== null
            sourceComponent: TrayMenu {
                item: root.item
                pinned: root.pinned
                maxHeight: root.room - Theme.padding * 2
                onDone: root.done()
                onPinToggled: root.pinToggled(root.item)
            }
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

// Popup anclado a un módulo; se abre hacia el centro de la pantalla.
PopupWindow {
    id: root

    required property var bar
    required property Item target
    property bool open: false
    property bool holdsBar: true
    default property alias content: holder.data

    readonly property int side: ({ bottom: Edges.Top, top: Edges.Bottom, left: Edges.Right, right: Edges.Left })[bar.position]

    visible: open
    color: "transparent"
    implicitWidth: Math.max(1, holder.childrenRect.width + Theme.padding * 2)
    implicitHeight: Math.max(1, holder.childrenRect.height + Theme.padding * 2)

    anchor {
        item: root.target
        edges: root.side
        gravity: root.side
        adjustment: PopupAdjustment.Slide
        margins {
            top: root.bar.position === "bottom" ? -14 : 0
            bottom: root.bar.position === "top" ? -14 : 0
            left: root.bar.position === "right" ? -14 : 0
            right: root.bar.position === "left" ? -14 : 0
        }
    }

    BackgroundEffect.blurRegion: Region {
        width: Theme.blur ? root.width : 0
        height: Theme.blur ? root.height : 0
        radius: Theme.radius
    }

    // El compositor puede cerrarlo al hacer clic afuera.
    onClosed: open = false

    property bool holding: false
    function syncHold(): void {
        const next = open && holdsBar;
        if (next === holding)
            return;
        holding = next;
        bar.holds += next ? 1 : -1;
    }
    onOpenChanged: syncHold()
    Component.onDestruction: if (holding && bar) bar.holds -= 1

    Surface {
        anchors.fill: parent
        color: Theme.popup
    }
    Item {
        id: holder
        x: Theme.padding
        y: Theme.padding
    }
}

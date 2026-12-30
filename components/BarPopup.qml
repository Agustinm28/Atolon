import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Popup anclado a un módulo; se abre hacia el centro de la pantalla.
PopupWindow {
    id: root

    required property var bar
    required property Item target
    property bool open: false
    property bool holdsBar: true
    // Quickshell no redibuja bien un popup que cambia de tamaño mientras está
    // abierto. Si el contenido varía, se fija aquí el tamaño máximo: la ventana
    // queda constante y solo cambia el panel que contiene.
    property size canvas: Qt.size(0, 0)
    readonly property bool fixed: canvas.width > 0
    // Lugar que queda entre el panel y las puntas de la ventana, para que uno ancho
    // no toque el borde de la pantalla.
    property real inset: 0
    // Del borde del módulo al popup: lo que falta hasta el borde de la barra y 8 px.
    readonly property real gap: bar.pad + 8
    // Con paneles sueltos, cada uno dibuja su fondo y el espacio entre ellos queda libre.
    // Son hijos directos del contenido; hasta dos.
    property var cards: null
    readonly property real padding: cards ? 0 : Theme.padding
    default property alias content: holder.data
    readonly property alias hovered: hover.hovered

    readonly property int side: ({ bottom: Edges.Top, top: Edges.Bottom, left: Edges.Right, right: Edges.Left })[bar.position]

    visible: false
    color: "transparent"
    implicitWidth: fixed ? canvas.width : panel.width
    implicitHeight: fixed ? canvas.height : panel.height

    anchor {
        item: root.target
        edges: root.side
        gravity: root.side
        adjustment: PopupAdjustment.Slide
        margins {
            top: root.bar.position === "bottom" ? -root.gap : 0
            bottom: root.bar.position === "top" ? -root.gap : 0
            left: root.bar.position === "right" ? -root.gap : 0
            right: root.bar.position === "left" ? -root.gap : 0
        }
    }

    mask: Region {
        CardRegion { base: panel; card: root.cards ? root.cards[0] ?? null : panel; radius: 0 }
        CardRegion { base: panel; card: root.cards?.[1] ?? null; radius: 0 }
    }

    BackgroundEffect.blurRegion: Region {
        CardRegion { base: panel; card: root.cards ? root.cards[0] ?? null : panel; on: Theme.blur }
        CardRegion { base: panel; card: root.cards?.[1] ?? null; on: Theme.blur }
    }

    // Para el botón que abre el popup: el mismo clic que lo cierra desde afuera
    // no debe volver a abrirlo.
    property double closedAt: 0
    function toggle(): void {
        open = !open && Date.now() - closedAt >= 250;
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
    onOpenChanged: {
        // Los que toman el foco son paneles: el anterior se cierra antes de
        // mostrar este. Los demás son etiquetas.
        const wait = open && grabFocus && ShellState.popupOpened(root);
        if (!open) {
            ShellState.popupClosed(root);
            closedAt = Date.now();
        }
        if (wait) {
            showTimer.start();
        } else {
            showTimer.stop();
            visible = open;
        }
        syncHold();
    }
    // KWin descarta un popup con foco si otro panel todavía tiene el teclado.
    Timer {
        id: showTimer
        interval: 60
        onTriggered: root.visible = root.open
    }
    Component.onDestruction: {
        ShellState.popupClosed(root);
        if (holding && bar)
            bar.holds -= 1;
    }

    // Centro del destino sobre el eje de la barra, que abarca todo el borde.
    property real center: 0
    onVisibleChanged: if (visible) {
        const p = target.mapToItem(null, target.width / 2, target.height / 2);
        center = bar.vertical ? p.y : p.x;
    }
    // Posición de la ventana en la pantalla.
    function screenX(): real {
        const at = target.mapToItem(null, 0, 0).x;
        if (bar.position === "left")
            return at + target.width + gap;
        if (bar.position === "right")
            return bar.screen.width - bar.depth + at - gap - width;
        return Math.max(0, Math.min(bar.edge - width, center - width / 2));
    }
    function screenY(): real {
        const at = target.mapToItem(null, 0, 0).y;
        if (bar.position === "bottom")
            return bar.screen.height - bar.depth + at - gap - height;
        if (bar.position === "top")
            return at + target.height + gap;
        return Math.max(0, Math.min(bar.edge - height, center - height / 2));
    }
    // Reproduce el ajuste del compositor para centrar el panel sobre el destino.
    function along(window: real, size: real): real {
        const start = Math.max(0, Math.min(bar.edge - window, center - window / 2));
        return Math.round(Math.max(inset, Math.min(window - size - inset, center - size / 2 - start)));
    }

    Surface {
        id: panel
        color: root.cards ? "transparent" : Theme.popup
        border.width: root.cards ? 0 : Theme.borderWidth
        width: Math.max(1, holder.childrenRect.width + root.padding * 2)
        height: Math.max(1, holder.childrenRect.height + root.padding * 2)
        x: !root.fixed || root.bar.position === "left" ? 0
            : root.bar.position === "right" ? root.width - width : root.bar.vertical ? 0 : root.along(root.width, width)
        y: !root.fixed || root.bar.position === "top" ? 0
            : root.bar.position === "bottom" ? root.height - height : root.along(root.height, height)

        HoverHandler { id: hover }

        Item {
            id: holder
            x: root.padding
            y: root.padding
        }
    }
}

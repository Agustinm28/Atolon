import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.menu
import qs.services

PanelWindow {
    id: root

    required property var modelData

    readonly property string mode: Config.modes.includes(Config.bar.mode) ? Config.bar.mode : "pill"
    readonly property string position: Config.positions.includes(Config.bar.position) ? Config.bar.position : "bottom"
    readonly property bool vertical: position === "left" || position === "right"
    readonly property bool autohide: Config.bar.autohide
    readonly property int thickness: Math.max(32, Config.bar.thickness)
    readonly property int margin: mode === "full" ? 0 : Math.max(0, Config.bar.margin)
    // Lado de los botones cuadrados de los módulos.
    readonly property int cell: thickness - Theme.padding * 2
    readonly property int strip: thickness + margin
    readonly property real edge: vertical ? height : width

    // Los módulos lo incrementan mientras necesitan la barra a la vista.
    property int holds: 0
    property bool attention: false
    readonly property bool wanted: !autohide || hover.hovered || holds > 0 || menuOpen || clipboardOpen || attention
    property bool revealed: true
    readonly property bool menuOpen: ShellState.menuScreen === screen.name
    readonly property bool clipboardOpen: ShellState.clipboardScreen === screen.name

    // Partes de la barra que reciben clics, en coordenadas de la pantalla.
    function hitArea(index: int): rect {
        const item = mode === "islands" ? [startSection, centerSection, endSection][index] : index === 0 ? track : null;
        if (!item || !revealed)
            return Qt.rect(0, 0, 0, 0);
        const nested = item !== track;
        return Qt.rect((position === "right" ? screen.width - strip : 0) + track.x + (nested ? item.x : 0),
            (position === "bottom" ? screen.height - strip : 0) + track.y + (nested ? item.y : 0), item.width, item.height);
    }

    onWantedChanged: {
        if (wanted) {
            hideTimer.stop();
            revealed = true;
        } else {
            hideTimer.restart();
        }
    }
    readonly property string screenName: modelData.name
    Component.onCompleted: {
        ShellState.setBar(screenName, root);
        if (!wanted)
            hideTimer.restart();
    }
    Component.onDestruction: if (ShellState.bars[screenName] === root) ShellState.setBar(screenName, null)

    screen: modelData
    color: "transparent"
    implicitWidth: strip
    implicitHeight: strip
    exclusionMode: autohide ? ExclusionMode.Ignore : ExclusionMode.Normal
    exclusiveZone: autohide ? 0 : strip
    WlrLayershell.namespace: "atolon-bar"
    WlrLayershell.layer: WlrLayer.Top

    anchors {
        left: root.position !== "right"
        right: root.position !== "left"
        top: root.position !== "bottom"
        bottom: root.position !== "top"
    }

    // Oculta, solo recibe el puntero una franja de 2 px sobre el borde. A la vista,
    // incluye el margen para que el puntero no la pierda al tocar el borde.
    mask: Region {
        readonly property bool whole: root.revealed && root.autohide
        x: root.revealed ? (root.vertical ? 0 : track.x) : (root.position === "right" ? root.width - 2 : root.vertical ? 0 : track.x)
        y: root.revealed ? (root.vertical ? track.y : 0) : (root.position === "bottom" ? root.height - 2 : root.vertical ? track.y : 0)
        width: root.revealed ? (root.vertical ? root.strip : track.width) : (root.vertical ? 2 : track.width)
        height: root.revealed ? (root.vertical ? track.height : root.strip) : (root.vertical ? track.height : 2)

        // Con la barra fija, los huecos entre islas dejan pasar los clics.
        Region {
            intersection: Intersection.Subtract
            readonly property bool on: root.mode === "islands" && !root.autohide
            x: root.vertical ? 0 : track.x + startSection.width
            y: root.vertical ? track.y + startSection.height : 0
            width: !on ? 0 : root.vertical ? root.strip : Math.max(0, centerSection.x - startSection.width)
            height: !on ? 0 : root.vertical ? Math.max(0, centerSection.y - startSection.height) : root.strip
        }
        Region {
            intersection: Intersection.Subtract
            readonly property bool on: root.mode === "islands" && !root.autohide
            x: root.vertical ? 0 : track.x + centerSection.x + centerSection.width
            y: root.vertical ? track.y + centerSection.y + centerSection.height : 0
            width: !on ? 0 : root.vertical ? root.strip : Math.max(0, endSection.x - centerSection.x - centerSection.width)
            height: !on ? 0 : root.vertical ? Math.max(0, endSection.y - centerSection.y - centerSection.height) : root.strip
        }
    }

    component BlurPart: Region {
        required property Item target
        property bool on: true
        readonly property bool active: on && Theme.blur && track.visible && target.visible
        readonly property bool nested: target !== track
        x: Math.round(track.x + (nested ? target.x : 0))
        y: Math.round(track.y + (nested ? target.y : 0))
        width: active ? Math.round(target.width) : 0
        height: active ? Math.round(target.height) : 0
        radius: root.mode === "full" ? 0 : Theme.radius
    }

    BackgroundEffect.blurRegion: Region {
        BlurPart { target: track; on: root.mode !== "islands" }
        BlurPart { target: startSection; on: root.mode === "islands" }
        BlurPart { target: centerSection; on: root.mode === "islands" }
        BlurPart { target: endSection; on: root.mode === "islands" }
    }

    // El menú solo existe mientras está abierto.
    LazyLoader {
        active: root.menuOpen
        AppMenu { bar: root }
    }

    Timer {
        id: hideTimer
        interval: Config.bar.hideDelay
        onTriggered: root.revealed = false
    }

    Item {
        anchors.fill: parent
        HoverHandler { id: hover }

        Item {
            id: track

            readonly property real gap: Theme.spacing * 2
            readonly property real sideMax: Math.max(startSection.natural, endSection.natural)
            readonly property real usable: root.edge - root.margin * 2
            readonly property real extent: {
                if (root.mode === "full")
                    return root.edge;
                if (root.mode === "islands")
                    return usable;
                // El centro queda centrado, así que ambos lados reservan lo mismo.
                const fit = centerSection.natural + (sideMax > 0 ? (sideMax + gap) * 2 : 0);
                const wanted = Config.bar.length > 0 ? usable * Math.min(1, Config.bar.length) : 0;
                return Math.min(usable, Math.max(fit, wanted));
            }
            readonly property real travel: root.strip + 2
            property real offset: root.revealed ? 0 : travel

            Behavior on offset {
                NumberAnimation { duration: Theme.animation; easing.type: Easing.OutCubic }
            }

            // Deja de dibujarse mientras está oculta.
            visible: offset < travel
            width: root.vertical ? root.thickness : extent
            height: root.vertical ? extent : root.thickness
            x: root.position === "left" ? root.margin - offset
                : root.position === "right" ? offset
                : Math.round((root.width - width) / 2)
            y: root.position === "top" ? root.margin - offset
                : root.position === "bottom" ? offset
                : Math.round((root.height - height) / 2)

            Surface {
                anchors.fill: parent
                visible: root.mode !== "islands"
                radius: root.mode === "full" ? 0 : Theme.radius
            }

            // Un clic en una parte vacía cierra el panel abierto.
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: ShellState.closeAll()
            }

            Section {
                id: startSection
                bar: root
                modules: Config.bar.start
            }
            Section {
                id: centerSection
                bar: root
                modules: Config.bar.center
                maxExtent: (root.mode === "full" ? root.edge : track.usable) - (track.sideMax > 0 ? (track.sideMax + track.gap) * 2 : 0)
                x: root.vertical ? 0 : Math.round((track.width - width) / 2)
                y: root.vertical ? Math.round((track.height - height) / 2) : 0
            }
            Section {
                id: endSection
                bar: root
                modules: Config.bar.end
                x: root.vertical ? 0 : track.width - width
                y: root.vertical ? track.height - height : 0
            }
        }
    }
}

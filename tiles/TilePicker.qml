import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Diseños para acomodar la ventana activa. Se elige una zona con el puntero o
// con las flechas.
Scope {
    id: root

    required property var screen

    // En un monitor vertical, las zonas van una sobre otra.
    readonly property bool portrait: screen.height > screen.width
    readonly property var layouts: TileLayouts.shown.map(l => portrait ? l.zones.map(z => [z[1], z[0], z[3], z[2]]) : l.zones)
    readonly property int columns: Math.min(3, layouts.length)
    property int layout: 0
    property int zone: 0
    // La ventana que estaba activa: al abrirse, el panel toma el teclado.
    property var target: null
    Component.onCompleted: {
        const w = Badges.windows.find(o => o.active);
        if (w)
            target = { id: w.id, title: w.title, icon: w.model.decoration };
    }

    function close(): void { ShellState.tilesScreen = ""; }
    function apply(l: int, z: int): void {
        if (target)
            Desktop.tile(target.id, layouts[l][z]);
        close();
    }
    // Recorre las zonas una tras otra, también entre diseños.
    function step(by: int): void {
        const next = zone + by;
        if (next >= 0 && next < layouts[layout].length) {
            zone = next;
            return;
        }
        layout = (layout + by + layouts.length) % layouts.length;
        zone = by > 0 ? 0 : layouts[layout].length - 1;
    }
    function jump(by: int): void {
        const next = layout + by;
        if (next < 0 || next >= layouts.length)
            return;
        layout = next;
        zone = Math.min(zone, layouts[next].length - 1);
    }

    Backdrop { except: root.screen.name; onPressed: root.close() }

    PanelWindow {
        id: window

        screen: root.screen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        anchors { left: true; right: true; top: true; bottom: true }
        WlrLayershell.namespace: "atolon-tiles"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        mask: Region {
            width: window.width
            height: window.height
            BarCutout { screenName: root.screen.name }
        }
        BackgroundEffect.blurRegion: Region {
            x: panel.x
            y: panel.y
            width: Theme.blur ? panel.width : 0
            height: Theme.blur ? panel.height : 0
            radius: Theme.radius
        }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: root.close() }

        Surface {
            id: panel
            readonly property int cardWidth: root.portrait ? 96 : 168
            readonly property int cardHeight: root.portrait ? 168 : 96

            color: Theme.popup
            width: Math.max(320, grid.width + 40)
            height: grid.y + grid.height + 20
            x: Math.round((window.width - width) / 2)
            y: Math.round((window.height - height) / 2)
            focus: true
            NumberAnimation on opacity { from: 0; to: 1; duration: Theme.animation; easing.type: Easing.OutCubic }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) root.close();
                else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) root.step(1);
                else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) root.step(-1);
                else if (event.key === Qt.Key_Down) root.jump(root.columns);
                else if (event.key === Qt.Key_Up) root.jump(-root.columns);
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) root.apply(root.layout, root.zone);
                else return;
                event.accepted = true;
            }

            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

            AppIcon { id: icon; x: 20; y: 18; width: 22; height: 22; visible: root.target !== null; source: root.target?.icon ?? "" }
            Label {
                x: root.target ? 52 : 20
                width: parent.width - x - 20
                anchors.verticalCenter: icon.verticalCenter
                text: root.target?.title ?? I18n.tr("No hay una ventana activa para acomodar")
                color: root.target ? Theme.text : Theme.textMuted
                font.weight: Font.DemiBold
            }

            Grid {
                id: grid
                x: Math.round((parent.width - width) / 2)
                y: 56
                columns: root.columns
                spacing: 14
                opacity: root.target ? 1 : 0.4
                enabled: root.target !== null

                Repeater {
                    model: root.layouts
                    Item {
                        id: card
                        required property var modelData
                        required property int index
                        width: panel.cardWidth
                        height: panel.cardHeight

                        Repeater {
                            model: card.modelData
                            Rectangle {
                                id: area
                                required property var modelData
                                required property int index
                                readonly property bool chosen: root.target !== null && root.layout === card.index && root.zone === index
                                x: modelData[0] * card.width + 2
                                y: modelData[1] * card.height + 2
                                width: modelData[2] * card.width - 4
                                height: modelData[3] * card.height - 4
                                radius: Theme.radiusSmall
                                color: chosen ? Theme.accent : Theme.surfaceHover
                                border.width: 1
                                border.color: chosen ? Theme.accent : Theme.border
                                Behavior on color { ColorAnimation { duration: Theme.animation / 2 } }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    // Solo al moverse: el puntero quieto no cambia lo elegido con el teclado.
                                    onPositionChanged: {
                                        root.layout = card.index;
                                        root.zone = area.index;
                                    }
                                    onClicked: root.apply(card.index, area.index)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

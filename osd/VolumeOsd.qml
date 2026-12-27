import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Indicador de volumen que aparece al usar las teclas o la rueda sobre la barra.
// La ventana solo existe mientras se muestra y no recibe el puntero.
Scope {
    id: root

    property bool microphone: false
    property bool shown: false
    // Mantiene la ventana hasta que termina la animación de salida.
    property bool lingering: false
    property string activeScreen: ""

    readonly property var node: microphone ? Audio.source : Audio.sink
    readonly property bool muted: node?.audio?.muted ?? false
    readonly property real volume: node?.audio?.volume ?? 0

    function show(input: bool): void {
        if (!Config.osd.enabled)
            return;
        microphone = input;
        if (!node?.audio)
            return;
        hideTimer.restart();
        if (Config.osd.allScreens || Quickshell.screens.length < 2) {
            reveal();
        } else {
            Desktop.withActiveOutput(name => {
                root.activeScreen = name;
                root.reveal();
            });
        }
    }
    function reveal(): void {
        linger.stop();
        lingering = true;
        shown = true;
    }

    VolumeKeys { onPressed: microphone => root.show(microphone) }
    Connections {
        target: Audio
        function onAdjusted() { root.show(false); }
    }
    Timer {
        id: hideTimer
        interval: 1600
        onTriggered: {
            root.shown = false;
            linger.restart();
        }
    }
    Timer {
        id: linger
        interval: Theme.animation + 50
        onTriggered: root.lingering = false
    }

    Variants {
        model: !root.lingering ? [] : Config.osd.allScreens ? Quickshell.screens
            : [Quickshell.screens.find(s => s.name === root.activeScreen) ?? Quickshell.screens[0]]

        PanelWindow {
            id: window

            required property var modelData
            // Queda por encima de la barra si comparte el borde.
            readonly property int barSpace: Config.bar.position !== "bottom" ? 36
                : BarMetrics.thickness + (Config.bar.mode === "full" ? 0 : Config.bar.margin)
            property bool entered: false
            readonly property bool visibleNow: entered && root.shown
            Component.onCompleted: entered = true

            screen: modelData
            color: "transparent"
            implicitWidth: 240
            implicitHeight: 48 + 12
            exclusionMode: ExclusionMode.Ignore
            anchors.bottom: true
            margins.bottom: barSpace
            WlrLayershell.namespace: "atolon-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            mask: Region {}

            BackgroundEffect.blurRegion: Region {
                width: Theme.blur && window.visibleNow ? panel.width : 0
                height: Theme.blur && window.visibleNow ? panel.height : 0
                radius: Theme.radius
            }

            Surface {
                id: panel
                width: parent.width
                height: 48
                color: Theme.popup
                opacity: window.visibleNow ? 1 : 0
                y: window.visibleNow ? 0 : 8
                Behavior on opacity { NumberAnimation { duration: Theme.animation } }
                Behavior on y { NumberAnimation { duration: Theme.animation; easing.type: Easing.OutCubic } }

                Symbol {
                    id: icon
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.microphone ? (root.muted ? "mic_off" : "mic") : Audio.icon(root.volume, root.muted)
                    color: root.muted ? Theme.textMuted : Theme.text
                }
                Rectangle {
                    x: 48
                    anchors.verticalCenter: parent.verticalCenter
                    width: percent.x - x - 8
                    height: 6
                    radius: 3
                    color: Theme.surfaceHover

                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, root.volume))
                        height: parent.height
                        radius: 3
                        color: root.muted ? Theme.textMuted : Theme.accent
                        Behavior on width { NumberAnimation { duration: Theme.animation / 2; easing.type: Easing.OutCubic } }
                    }
                }
                Label {
                    id: percent
                    x: parent.width - width - 16
                    width: 40
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    text: Math.round(root.volume * 100) + I18n.tr(" %")
                    color: root.muted ? Theme.textMuted : Theme.text
                    font.pixelSize: Theme.fontSize + 1
                    font.weight: Font.DemiBold
                }
            }
        }
    }
}

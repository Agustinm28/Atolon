import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.components
import qs.config

// Ícono de bandeja que sigue al puntero mientras se lo arrastra. Va en una capa
// propia porque la barra y el drawer son ventanas distintas.
PanelWindow {
    id: root

    required property string icon
    // Módulo de la barra que se arrastra, en lugar de un ícono.
    property string module: ""
    // En coordenadas de la pantalla.
    required property point at
    // Contorno del lugar donde caería; vacío si no hay.
    required property rect goal

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    mask: Region {}
    WlrLayershell.namespace: "atolon-drag"
    WlrLayershell.layer: WlrLayer.Overlay

    Rectangle {
        visible: root.goal.width > 0
        x: root.goal.x
        y: root.goal.y
        width: root.goal.width
        height: root.goal.height
        radius: Math.min(Theme.radius, height / 2, width / 2)
        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
        border.width: 2
        border.color: Theme.accent
    }
    Surface {
        visible: root.module !== ""
        x: root.at.x - width / 2
        y: root.at.y - height / 2
        width: 40
        height: 40
        radius: Theme.radiusSmall
        color: Theme.popup
        ModuleFace { anchors.fill: parent; module: root.module }
    }
    IconImage {
        visible: root.module === ""
        x: root.at.x - width / 2
        y: root.at.y - height / 2
        implicitSize: 26
        source: root.icon
    }
}

import QtQuick
import Quickshell
import Quickshell.Wayland

// Detecta los clics en los monitores que no muestran el panel abierto.
Variants {
    id: root

    required property string except
    signal pressed

    model: Quickshell.screens.filter(s => s.name !== except)

    PanelWindow {
        id: backdrop
        required property var modelData
        screen: modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        anchors { left: true; right: true; top: true; bottom: true }
        WlrLayershell.namespace: "atolon-backdrop"
        WlrLayershell.layer: WlrLayer.Overlay
        mask: Region {
            width: backdrop.width
            height: backdrop.height
            BarCutout { screenName: backdrop.modelData.name }
        }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: root.pressed() }
    }
}

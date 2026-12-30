import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config

// Oscurece los monitores y pide la contraseña en el activo.
Scope {
    id: root

    required property var flow
    property string activeScreen: ""
    readonly property string shown: (Quickshell.screens.find(s => s.name === activeScreen) ?? Quickshell.screens[0])?.name ?? ""

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window
            required property var modelData
            readonly property bool main: modelData.name === root.shown

            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            anchors { left: true; right: true; top: true; bottom: true }
            WlrLayershell.namespace: "atolon-authorization"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            BackgroundEffect.blurRegion: Region {
                x: form.x
                y: form.y
                width: Theme.blur && window.main ? form.width : 0
                height: Theme.blur && window.main ? form.height : 0
                radius: Theme.radius
            }

            // Un clic afuera no cancela: perdería lo escrito sin querer.
            Rectangle {
                anchors.fill: parent
                color: "#80000000"
                NumberAnimation on opacity { from: 0; to: 1; duration: Theme.animation }
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
            }
            Loader {
                id: form
                x: Math.round((window.width - width) / 2)
                y: Math.round((window.height - height) / 2)
                active: window.main
                focus: true
                sourceComponent: AuthorizationForm { focus: true; flow: root.flow }
                NumberAnimation on opacity { from: 0; to: 1; duration: Theme.animation; easing.type: Easing.OutCubic }
            }
        }
    }
}

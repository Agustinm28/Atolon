import QtQuick
import QtQuick.Effects
import "Settings.js" as Settings

// Lo que muestra Plasma mientras carga el escritorio: el mismo fondo del inicio de
// sesión, que al final queda nítido, como el del escritorio.
Rectangle {
    id: root

    // Plasma la va subiendo; en 5 el escritorio ya está dibujado detrás.
    property int stage: 0
    readonly property bool ending: stage >= 5
    readonly property var settings: Settings.data

    color: "black"

    Image {
        id: photo
        anchors.fill: parent
        source: root.settings.wallpaper ? "file://" + root.settings.wallpaper.split("/").map(encodeURIComponent).join("/") : ""
        sourceSize: Qt.size(Screen.width * Screen.devicePixelRatio, Screen.height * Screen.devicePixelRatio)
        fillMode: Image.PreserveAspectCrop
    }
    Item {
        anchors.fill: parent
        opacity: root.ending ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

        MultiEffect {
            anchors.fill: parent
            visible: root.settings.blur && photo.status === Image.Ready && GraphicsInfo.api !== GraphicsInfo.Software
            source: photo
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: 64
        }
        Rectangle { anchors.fill: parent; color: "black"; opacity: 0.45 }
        Text {
            anchors.centerIn: parent
            text: "progress_activity"
            color: root.settings.accent
            font.family: "Material Symbols Rounded"
            font.pixelSize: 48
            RotationAnimator on rotation { from: 0; to: 360; duration: 1000; loops: Animation.Infinite }
        }
    }
}

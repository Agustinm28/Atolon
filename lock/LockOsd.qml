import QtQuick

// Indicador de volumen y brillo durante el bloqueo. Plasma lo busca por su
// nombre, le escribe estas propiedades y llama a show().
Rectangle {
    id: root

    required property var settings
    objectName: "onScreenDisplay"
    property var osdValue: 0
    property int osdMaxValue: 100
    property string osdAdditionalText: ""
    property bool showingProgress: false
    property string icon: ""

    function show(): void {
        visible = true;
        timer.restart();
    }

    visible: false
    width: 240
    height: 48
    radius: settings.look.radius
    color: settings.look.popup
    border.width: 1
    border.color: settings.look.border

    Timer { id: timer; interval: 1600; onTriggered: root.visible = false }

    Text {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        font.family: "Material Symbols Rounded"
        font.pixelSize: 20
        color: root.settings.look.text
        text: /brightness/.test(root.icon) ? "brightness_6" : /mic/.test(root.icon) ? (/muted/.test(root.icon) ? "mic_off" : "mic")
            : /muted/.test(root.icon) ? "volume_off" : /volume|audio/.test(root.icon) ? "volume_up" : "info"
    }
    Rectangle {
        visible: root.showingProgress
        x: 48
        anchors.verticalCenter: parent.verticalCenter
        width: 128
        height: 6
        radius: 3
        color: root.settings.look.surfaceHover
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, Number(root.osdValue) / Math.max(1, root.osdMaxValue)))
            height: 6
            radius: 3
            color: root.settings.look.accent
        }
    }
    Text {
        x: root.showingProgress ? parent.width - width - 16 : 48
        width: root.showingProgress ? implicitWidth : parent.width - 64
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
        font.family: root.settings.look.fontFamily
        font.pixelSize: 13
        color: root.settings.look.text
        text: root.showingProgress ? Math.round(Number(root.osdValue)) + "%" : String(root.osdValue)
    }
}

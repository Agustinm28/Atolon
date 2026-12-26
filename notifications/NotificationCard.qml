import QtQuick
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Una notificación, tanto en pantalla como en el historial.
Rectangle {
    id: root

    required property var notification
    property string when: ""
    readonly property alias hovered: hover.hovered
    // Copia de los datos: la notificación se destruye al cerrarse, antes de que
    // termine la animación de salida.
    property var info: ({ appName: "", summary: "", body: "", image: "", icon: "", critical: false, timeout: 0, buttons: [] })

    function sync(): void {
        const n = notification;
        if (!n)
            return;
        const entry = Apps.byId[n.desktopEntry];
        info = {
            appName: n.appName,
            summary: n.summary,
            // Sin imágenes embebidas: podrían cargar contenido remoto.
            body: n.body.replace(/<img[^>]*>/gi, "").trim(),
            image: n.image,
            icon: (n.appIcon || (entry ? entry.icon : "") || "dialog-information").replace("file://", ""),
            critical: n.urgency === NotificationUrgency.Critical,
            timeout: n.expireTimeout,
            buttons: Array.from(n.actions).filter(a => a.identifier !== "default" && a.text)
                .map(a => ({ text: a.text, run: () => a.invoke() }))
        };
    }

    Component.onCompleted: sync()
    Connections {
        target: root.notification
        function onSummaryChanged() { root.sync(); }
        function onBodyChanged() { root.sync(); }
        function onImageChanged() { root.sync(); }
        function onAppIconChanged() { root.sync(); }
        function onActionsChanged() { root.sync(); }
        function onUrgencyChanged() { root.sync(); }
        function onExpireTimeoutChanged() { root.sync(); }
    }

    signal closed
    signal activated

    implicitHeight: content.height + 20
    radius: Theme.radius
    color: Theme.popup
    border.width: Theme.borderWidth
    border.color: info.critical ? Theme.attention : Theme.border

    HoverHandler { id: hover }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: event => event.button === Qt.MiddleButton ? root.closed() : root.activated()
    }

    Column {
        id: content
        x: 12
        y: 10
        width: parent.width - 24
        spacing: 6

        Item {
            width: parent.width
            height: 20

            AppIcon {
                id: icon
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                source: root.info.icon
                fallback: "dialog-information"
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                x: 24
                width: close.x - x - 6
                text: root.info.appName + (root.when ? "  ·  " + root.when : "")
                color: Theme.textMuted
            }
            Pressable {
                id: close
                anchors.verticalCenter: parent.verticalCenter
                x: parent.width - width + 4
                width: 24
                height: 24
                opacity: root.hovered ? 1 : 0.5
                onClicked: root.closed()
                Symbol { anchors.centerIn: parent; text: "close"; font.pixelSize: 16 }
            }
        }

        Row {
            width: parent.width
            spacing: 10

            ClippingRectangle {
                visible: root.info.image !== ""
                width: 48
                height: 48
                radius: Theme.radiusSmall
                color: "transparent"
                Image {
                    anchors.fill: parent
                    source: root.info.image
                    sourceSize: Qt.size(96, 96)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            Column {
                width: parent.width - (root.info.image !== "" ? 58 : 0)
                spacing: 2
                Label {
                    width: parent.width
                    text: root.info.summary
                    font.weight: Font.DemiBold
                    font.pixelSize: Theme.fontSize + 1
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                }
                Label {
                    width: parent.width
                    visible: root.info.body !== ""
                    text: root.info.body
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: 5
                    linkColor: Theme.accent
                    onLinkActivated: link => {
                        if (/^(https?|mailto):/i.test(link))
                            Qt.openUrlExternally(link);
                    }
                }
            }
        }

        Flow {
            visible: root.info.buttons.length > 0
            width: parent.width
            spacing: 6

            Repeater {
                model: root.info.buttons
                Pressable {
                    required property var modelData
                    filled: true
                    width: Math.min(text.implicitWidth + 24, content.width)
                    height: 30
                    onClicked: modelData.run()
                    Label {
                        id: text
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - 16)
                        text: parent.modelData.text
                    }
                }
            }
        }
    }
}

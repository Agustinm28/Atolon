import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Lo primero que se ve en una instalación nueva: lo básico para empezar.
Item {
    id: root

    signal finished
    signal more

    // Mientras esté conectada, la barra no se oculta. Si la barra se reinicia, vuelve
    // a conectarse.
    Socket {
        id: bar
        path: ShellState.welcomeSocket
        connected: true
    }
    Timer {
        running: !bar.connected
        interval: 1000
        repeat: true
        onTriggered: bar.connected = true
    }

    Flickable {
        id: scroll
        width: parent.width
        height: footer.y
        contentHeight: body.height + 56
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Scroller { view: scroll; inset: 2 }

        Column {
            id: body
            x: (scroll.width - width) / 2
            y: 32
            width: Math.min(620, scroll.width - 56)
            spacing: 22

            Column {
                width: parent.width
                spacing: 6
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: Quickshell.shellPath("assets/atolon.svg")
                    width: 56
                    height: 56
                    sourceSize: Qt.size(112, 112)
                }
                Item { width: 1; height: 4 }
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: I18n.tr("Te damos la bienvenida a Atolon")
                    font.pixelSize: Theme.fontSize + 12
                    font.weight: Font.DemiBold
                }
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: I18n.tr("Elegí cómo empezar. Todo se puede cambiar después")
                    color: Theme.textMuted
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                }
            }

            Row {
                width: parent.width
                spacing: 14
                Repeater {
                    model: Theme.own
                    ThemeCard {
                        required property string modelData
                        name: modelData
                        width: (body.width - 28) / 3
                    }
                }
            }

            Group {
                SelectOption {
                    title: I18n.tr("Idioma de Atolon")
                    options: [{ value: "", text: I18n.tr("Del sistema") }].concat(I18n.languages)
                    current: Config.language
                    onPicked: v => Config.language = v
                }
                Option {
                    title: I18n.tr("Forma de la barra")
                    Choice {
                        options: [{ value: "pill", text: I18n.tr("Píldora") }, { value: "islands", text: I18n.tr("Islas") }, { value: "full", text: I18n.tr("Completa") }]
                        current: Config.bar.mode
                        onPicked: v => Config.bar.mode = v
                    }
                }
                Option {
                    title: I18n.tr("Posición")
                    Choice {
                        options: [{ value: "bottom", text: I18n.tr("Abajo") }, { value: "top", text: I18n.tr("Arriba") }, { value: "left", text: I18n.tr("Izquierda") }, { value: "right", text: I18n.tr("Derecha") }]
                        current: Config.bar.position
                        onPicked: v => Config.bar.position = v
                    }
                }
                SwitchOption {
                    title: I18n.tr("Ocultar automáticamente")
                    note: I18n.tr("Aparece al llevar el puntero al borde. Mientras elegís, queda a la vista")
                    checked: Config.bar.autohide
                    onToggled: v => Config.bar.autohide = v
                }
            }

            Label {
                visible: !Session.replaced
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: I18n.tr("El panel de Plasma sigue en su lugar. Para usar solo Atolon: Configuración → Inicio y Plasma")
                color: Theme.textMuted
                wrapMode: Text.Wrap
                maximumLineCount: 3
            }
        }
    }

    Rectangle { y: footer.y; width: parent.width; height: 1; color: Theme.border }
    Item {
        id: footer
        y: parent.height - height
        width: parent.width
        height: 64
        Row {
            anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
            spacing: 8
            ActionButton { text: I18n.tr("Ver más opciones"); onClicked: root.more() }
            Pressable {
                width: Math.max(110, start.implicitWidth + 40)
                height: 34
                color: Theme.accent
                opacity: hovered ? 0.88 : 1
                onClicked: root.finished()
                Label { id: start; anchors.centerIn: parent; text: I18n.tr("Empezar"); color: Theme.accentText; font.weight: Font.DemiBold }
            }
        }
    }
}

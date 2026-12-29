import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// Vista previa de un tema: un escritorio en miniatura con sus colores.
Item {
    id: root

    required property string name
    readonly property bool current: Config.theme === name
    readonly property var tokens: Theme.recolored(Object.assign({}, Theme.base, Theme.parse(bundled), Theme.parse(custom)), Theme.chosenColor)
    readonly property color accent: Theme.fitted(Theme.chosenAccent || tokens.accent, tokens.text)

    height: 142

    FileView { id: bundled; path: Quickshell.shellPath("themes/" + root.name + ".json"); blockAllReads: true; printErrors: false }
    Connections { target: Config; function onReady() { custom.reload(); } }
    FileView { id: custom; path: Config.dir + "/themes/" + root.name + ".json"; blockAllReads: true; printErrors: false; watchChanges: true; onFileChanged: reload() }

    Rectangle {
        id: screen
        width: parent.width
        height: 112
        radius: Theme.radiusSmall
        gradient: Gradient {
            GradientStop { position: 0; color: "#33506b" }
            GradientStop { position: 1; color: "#14202e" }
        }
        border.width: root.current ? 2 : 1
        border.color: root.current ? Theme.accent : Theme.border

        Rectangle {
            x: (parent.width - width) / 2
            y: 16
            width: parent.width * 0.5
            height: 60
            radius: root.tokens.radius / 2
            color: root.tokens.popup
            border.width: root.tokens.borderWidth
            border.color: root.tokens.border
            Rectangle { x: 8; y: 8; width: parent.width - 16; height: 10; radius: 5; color: root.tokens.surfaceHover }
            Grid {
                x: 8
                y: 26
                columns: 4
                spacing: 6
                Repeater { model: 8; Rectangle { required property int index; width: 9; height: 9; radius: 3; color: index === 0 ? root.accent : root.tokens.textMuted } }
            }
        }
        Rectangle {
            x: (parent.width - width) / 2
            y: parent.height - height - 8
            width: parent.width * 0.8
            height: 18
            radius: Math.min(9, root.tokens.radius / 2)
            color: root.tokens.background
            border.width: root.tokens.borderWidth
            border.color: root.tokens.border
            Row {
                anchors.centerIn: parent
                spacing: 5
                Repeater { model: 5; Rectangle { required property int index; width: 8; height: 8; radius: 3; color: index === 2 ? root.accent : root.tokens.text } }
            }
        }
    }
    Label {
        y: 118
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: ({ atolon: "Atolon", sand: I18n.tr("Arena"), glass: I18n.tr("Vidrio") })[root.name] ?? root.name
        font.weight: root.current ? Font.DemiBold : Font.Normal
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Config.theme = root.name }
}

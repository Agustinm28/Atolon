import QtQuick
import qs.components
import qs.config
import qs.platform.kde

// App o carpeta del menú, en cuadrícula o en fila.
Pressable {
    id: root

    property var entry: null
    property var folderApps: []
    property string title: entry ? entry.name : ""
    property bool row: false
    // Espacio reservado a la derecha de una fila.
    property real trailing: 0
    property bool selected: false
    // Contenido que se mueve al arrastrar.
    readonly property alias body: body

    highlighted: selected
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    Item {
        id: body
        width: root.width
        height: root.height

        Item {
            id: icon
            width: root.row ? 28 : 40
            height: width
            x: root.row ? 10 : (parent.width - width) / 2
            y: root.row ? (parent.height - height) / 2 : 10

            AppIcon {
                anchors.fill: parent
                visible: root.entry !== null
                source: root.entry ? root.entry.icon : ""
                fallback: "application-x-executable"
            }

            Rectangle {
                anchors.fill: parent
                visible: root.entry === null && root.folderApps.length > 0
                radius: Theme.radiusSmall
                color: Theme.surface

                Grid {
                    anchors.centerIn: parent
                    columns: 2
                    spacing: 3

                    Repeater {
                        model: root.folderApps.slice(0, 4)
                        AppIcon {
                            required property var modelData
                            width: 15
                            height: 15
                            source: modelData.icon
                            fallback: "application-x-executable"
                        }
                    }
                }
            }
        }

        Label {
            x: root.row ? 50 : 4
            y: root.row ? (parent.height - height) / 2 : 56
            width: parent.width - x - 4 - root.trailing
            text: root.title
            horizontalAlignment: root.row ? Text.AlignLeft : Text.AlignHCenter
            wrapMode: root.row ? Text.NoWrap : Text.Wrap
            maximumLineCount: root.row ? 1 : 2
        }
    }
}

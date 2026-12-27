import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.config

// Menú de un ícono de bandeja con el estilo de Atolon. Los submenús
// reemplazan el contenido en lugar de abrir otra ventana.
Flickable {
    id: root

    required property var item
    property real maxHeight: 560
    property bool pinned: false
    // Submenús abiertos. Cada nivel conserva su propio QsMenuOpener porque al
    // liberar un menú se destruyen sus elementos, incluidos los submenús.
    property var path: []
    readonly property var current: path.length > 0 ? path[path.length - 1] : opener

    // Los textos solo dejan lugar para íconos o marcas si alguna entrada los tiene.
    readonly property int indent: current.children.values.some(e => !e.isSeparator && (e.icon !== "" || e.buttonType !== QsMenuButtonType.None)) ? 38 : 10

    function enter(entry: var): void {
        path = path.concat([level.createObject(root, { menu: entry })]);
    }
    function leave(): void {
        const last = path[path.length - 1];
        path = path.slice(0, -1);
        last.destroy();
    }

    signal done
    signal pinToggled

    width: 240
    height: Math.min(contentHeight, maxHeight)
    contentHeight: column.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Scroller { view: root; host: root }

    QsMenuOpener {
        id: opener
        menu: root.item.menu
    }
    Component { id: level; QsMenuOpener {} }

    Column {
        id: column
        width: root.width

        Item {
            width: parent.width
            height: 36

            Pressable {
                id: backButton
                visible: root.path.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: visible ? 30 : 0
                height: 30
                onClicked: root.leave()
                Symbol { anchors.centerIn: parent; text: "arrow_back"; font.pixelSize: 18 }
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                x: backButton.visible ? 38 : 10
                width: pin.x - x - 6
                text: root.path.length > 0 ? root.current.menu.text : (root.item.title || root.item.id)
                font.weight: Font.DemiBold
            }
            Pressable {
                id: pin
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                width: 30
                height: 30
                highlighted: root.pinned
                onClicked: root.pinToggled()
                Symbol {
                    anchors.centerIn: parent
                    text: "keep"
                    font.pixelSize: 18
                    color: root.pinned ? Theme.accent : Theme.textMuted
                }
            }
        }

        Repeater {
            model: root.current.children

            Item {
                id: line
                required property var modelData
                readonly property bool checkable: modelData.buttonType !== QsMenuButtonType.None
                width: root.width
                height: modelData.isSeparator ? 9 : 32

                Rectangle {
                    visible: line.modelData.isSeparator
                    anchors.centerIn: parent
                    width: parent.width
                    height: 1
                    color: Theme.border
                }
                Pressable {
                    anchors.fill: parent
                    visible: !line.modelData.isSeparator
                    enabled: line.modelData.enabled
                    opacity: enabled ? 1 : 0.45
                    onClicked: {
                        if (line.modelData.hasChildren) {
                            root.enter(line.modelData);
                        } else {
                            line.modelData.triggered();
                            root.done();
                        }
                    }

                    Symbol {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        visible: line.checkable && line.modelData.checkState !== Qt.Unchecked
                        text: "check"
                        font.pixelSize: 18
                    }
                    IconImage {
                        x: 11
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !line.checkable && line.modelData.icon !== ""
                        implicitSize: 16
                        source: line.modelData.icon
                    }
                    Label {
                        x: root.indent
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - x - 32
                        text: line.modelData.text
                    }
                    Symbol {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        visible: line.modelData.hasChildren
                        text: "chevron_right"
                        font.pixelSize: 18
                    }
                }
            }
        }
    }
}

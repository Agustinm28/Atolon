import QtQuick
import QtQuick.Dialogs
import QtQuick.Shapes
import qs.components
import qs.config

// Fila de colores: el propio del tema, el del fondo de pantalla, el de Plasma, los sugeridos y uno a elección.
Option {
    id: root

    property var colors: []
    // Vacío: el del tema.
    property string current: ""
    // Cómo se ve cada valor con el tema actual.
    property var shown: value => value
    property string dialogTitle: ""
    readonly property bool custom: current !== "" && !origins.includes(current) && !colors.includes(current)
    readonly property var origins: [Theme.fromPaper, Theme.fromPlasma]
    // De dónde sale el color elegido o el que está bajo el puntero; vacío si es uno fijo.
    property string pointed: ""
    readonly property string origin: pointed || (origins.includes(current) ? current : "")
    readonly property string originNote: origin === Theme.fromPaper ? I18n.tr("Del fondo de pantalla") : origin === Theme.fromPlasma ? I18n.tr("El que elegiste en Plasma") : ""
    signal picked(string value)

    component Dot: Rectangle {
        property bool on: false
        width: 26
        height: 26
        radius: 13
        border.width: on ? 3 : 1
        border.color: on ? Theme.text : Theme.border
    }

    // En una ventana angosta pasan a dos filas, para dejar lugar al título.
    Grid {
        columns: Math.min(root.colors.length + 4, Math.max(6, Math.floor((root.width - 230) / 32)))
        spacing: 6

        Repeater {
            model: ["", ...root.origins, ...root.colors]
            Dot {
                id: dot
                required property string modelData
                readonly property bool origin: root.origins.includes(modelData)
                color: root.shown(modelData)
                on: root.current === modelData
                Symbol {
                    anchors.centerIn: parent
                    visible: dot.modelData === "" || dot.origin
                    text: dot.modelData === "" ? "format_color_reset" : dot.modelData === Theme.fromPaper ? "wallpaper" : "desktop_windows"
                    font.pixelSize: 16
                    color: dot.color.r * 0.299 + dot.color.g * 0.587 + dot.color.b * 0.114 > 0.55 ? "#1b1b1b" : "#ffffff"
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: dot.origin
                    onContainsMouseChanged: if (hoverEnabled) {
                        // La descripción cambia: la fila no se achica bajo el puntero.
                        root.minimumHeight = containsMouse ? root.height : 52;
                        root.pointed = containsMouse ? dot.modelData : "";
                    }
                    onClicked: root.picked(dot.modelData)
                }
            }
        }

        // Multicolor; con un color propio elegido, lo muestra en el centro.
        Item {
            width: 26
            height: 26

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1
                    fillGradient: ConicalGradient {
                        centerX: 13
                        centerY: 13
                        GradientStop { position: 0; color: "#ff5f6d" }
                        GradientStop { position: 0.17; color: "#ffc34d" }
                        GradientStop { position: 0.34; color: "#7fdc6a" }
                        GradientStop { position: 0.5; color: "#4fd6d2" }
                        GradientStop { position: 0.67; color: "#5b8cff" }
                        GradientStop { position: 0.84; color: "#c56bf0" }
                        GradientStop { position: 1; color: "#ff5f6d" }
                    }
                    PathAngleArc { centerX: 13; centerY: 13; radiusX: 13; radiusY: 13; startAngle: 0; sweepAngle: 360 }
                }
            }
            Dot {
                visible: root.custom
                anchors.centerIn: parent
                width: 18
                height: 18
                radius: 9
                on: true
                border.width: 2
                color: root.custom ? root.shown(root.current) : "transparent"
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    picker.active = true;
                    picker.item.selectedColor = root.custom ? root.current : root.shown(root.current);
                    picker.item.open();
                }
            }
            Loader {
                id: picker
                active: false
                sourceComponent: ColorDialog {
                    title: root.dialogTitle
                    onAccepted: root.picked("#" + [selectedColor.r, selectedColor.g, selectedColor.b].map(v => Math.round(v * 255).toString(16).padStart(2, "0")).join(""))
                }
            }
        }
    }
}

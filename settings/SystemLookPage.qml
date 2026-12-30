import QtQuick
import QtQuick.Dialogs
import Quickshell.Widgets
import qs.components
import qs.config
import qs.platform.kde

// Aspecto de las apps y del escritorio, con lo que sigue al estilo de Atolon.
Column {
    id: root

    readonly property var info: SystemLook.info
    readonly property var can: info?.available ?? ({})
    readonly property bool busy: SystemLook.busy || SystemColors.busy
    readonly property bool following: SystemLook.following || SystemColors.active
    readonly property string error: SystemColors.error || SystemLook.error
    property bool allPapers: false
    // Pestaña de los fondos; vacía, la del que está en uso.
    property string papersTab: ""

    function followAll(on: bool): void {
        SystemColors.set(on);
        SystemLook.set(on, []);
    }

    width: parent ? parent.width : 0
    spacing: 20
    Component.onCompleted: SystemLook.load()

    component Follow: SwitchOption {
        property bool possible: true
        property string needs: ""
        property string about: ""
        note: possible ? about : needs
        enabled: possible && !root.busy
        opacity: possible ? 1 : 0.5
    }

    Group {
        title: I18n.tr("Apps y ventanas")
        SwitchOption {
            title: I18n.tr("Seguir el estilo de Atolon")
            note: root.busy ? I18n.tr("Aplicando los cambios…")
                : root.following ? I18n.tr("Elegí qué partes. Al apagarlo vuelve todo a como estaba")
                : I18n.tr("Dolphin, la configuración de Plasma y las demás apps toman el aspecto de Atolon. Lo que tenés ahora se guarda")
            enabled: !root.busy
            checked: root.following
            onToggled: v => root.followAll(v)
        }
        Rectangle { visible: root.following; x: 16; width: parent.width - 32; height: 1; color: Theme.border }
        Column {
            visible: root.following
            width: parent.width
            Follow {
                title: I18n.tr("Colores")
                about: I18n.tr("Los del tema y el acento, también en los bordes de las ventanas")
                checked: SystemColors.active
                onToggled: v => SystemColors.set(v)
            }
            Follow {
                title: I18n.tr("Bordes redondeados")
                about: I18n.tr("El redondeo de las ventanas y los botones acompaña al del tema")
                possible: root.can.shape ?? true
                needs: I18n.tr("Necesita el estilo Darkly o los bordes Klassy")
                checked: SystemLook.shape
                onToggled: v => SystemLook.set(v, ["shape"])
            }
            Follow {
                title: I18n.tr("Barras de título")
                about: I18n.tr("Más livianas: sin el ícono de la app y con botones sin fondo")
                possible: root.can.header ?? true
                needs: I18n.tr("Necesita los bordes Klassy")
                checked: SystemLook.header
                onToggled: v => SystemLook.set(v, ["header"])
            }
            Follow {
                title: I18n.tr("Transparencia")
                about: I18n.tr("La de los menús, las barras y el panel lateral de las apps")
                possible: root.can.opacity ?? true
                needs: I18n.tr("Necesita el estilo Darkly")
                checked: SystemLook.opacity
                onToggled: v => SystemLook.set(v, ["opacity"])
            }
            Follow {
                title: I18n.tr("Tipografía")
                about: I18n.tr("La misma familia que Atolon; el tamaño se elige aparte")
                checked: SystemLook.fonts
                onToggled: v => SystemLook.set(v, ["fonts"])
            }
            Follow {
                title: I18n.tr("Íconos")
                about: I18n.tr("Carpetas y lugares con tu color de acento; el resto son los tuyos, en su versión clara u oscura")
                checked: SystemLook.icons
                onToggled: v => SystemLook.set(v, ["icons"])
            }
        }
        Label {
            visible: root.error !== "" && !root.busy
            x: 16
            width: parent.width - 32
            bottomPadding: 12
            text: I18n.tr("No se pudo completar: ") + I18n.error(root.error)
            color: Theme.attention
            wrapMode: Text.Wrap
            maximumLineCount: 4
        }
    }

    Group {
        visible: root.info?.desktop ?? false
        title: I18n.tr("Fondo de pantalla")

        Item {
            width: parent.width
            height: tabs.height + 12
            Choice {
                id: tabs
                x: 16
                y: 12
                options: [{ value: "atolon", text: "Atolon" }, { value: "system", text: I18n.tr("Sistema") }]
                current: root.papersTab || ((root.info?.wallpapers ?? []).some(p => p.own && p.value === root.info.wallpaper) ? "atolon" : "system")
                onPicked: v => root.papersTab = v
            }
        }
        Grid {
            id: papers
            readonly property bool own: tabs.current === "atolon"
            // Tres filas, como la pestaña de Atolon.
            readonly property int few: 12
            readonly property var list: {
                const every = root.info?.wallpapers ?? [];
                const all = every.filter(p => (p.own === true) === own);
                if (own)
                    return all;
                const now = root.info?.wallpaper ?? "";
                // Uno elegido a mano no está en las carpetas del sistema.
                return !now || every.some(p => p.value === now) ? all : [{ value: now, preview: now }].concat(all);
            }
            // El que está en uso siempre queda a la vista.
            readonly property var shown: {
                if (own || root.allPapers)
                    return list;
                const now = list.filter(p => p.value === root.info.wallpaper);
                return now.concat(list.filter(p => !now.includes(p))).slice(0, few);
            }
            readonly property real cell: Math.floor((width - 32 - spacing * 3) / 4)
            width: parent.width
            columns: 4
            spacing: 10
            padding: 16
            topPadding: 12
            bottomPadding: 8

            Repeater {
                model: papers.shown
                Pressable {
                    id: paper
                    required property var modelData
                    readonly property bool on: modelData.value === root.info.wallpaper
                    width: papers.cell
                    height: Math.round(width * 9 / 16)
                    filled: true
                    enabled: !root.busy
                    onClicked: if (!on) SystemLook.choose("wallpaper", modelData.value)
                    ClippingRectangle {
                        anchors { fill: parent; margins: paper.on ? 4 : paper.hovered ? 2 : 0 }
                        radius: Math.max(0, Theme.radiusSmall - anchors.margins)
                        color: "transparent"
                        Image {
                            anchors.fill: parent
                            source: "file://" + encodeURI(paper.modelData.preview).replace(/#/g, "%23").replace(/\?/g, "%3F")
                            sourceSize.width: 320
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        visible: paper.on
                        radius: Theme.radiusSmall
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.accent
                    }
                }
            }
        }
        Option {
            title: I18n.tr("Otro fondo")
            note: I18n.tr("Se aplica en todas las pantallas")
            Row {
                spacing: 8
                ActionButton {
                    visible: !papers.own && papers.list.length > papers.few
                    text: root.allPapers ? I18n.tr("Ver menos") : I18n.tr("Ver todos")
                    onClicked: root.allPapers = !root.allPapers
                }
                ActionButton {
                    text: I18n.tr("Elegir archivo")
                    enabled: !root.busy
                    onClicked: {
                        picker.active = true;
                        picker.item.open();
                    }
                }
            }
        }
        Loader {
            id: picker
            active: false
            sourceComponent: FileDialog {
                title: I18n.tr("Elegir el fondo de pantalla")
                nameFilters: [I18n.tr("Imágenes (*.png *.jpg *.jpeg *.webp *.avif *.jxl)")]
                onAccepted: {
                    root.papersTab = "";
                    SystemLook.choose("wallpaper", decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, "")));
                }
            }
        }
    }

    Group {
        visible: root.info !== null
        title: I18n.tr("Íconos y puntero")
        SelectOption {
            title: I18n.tr("Íconos")
            note: SystemLook.icons ? I18n.tr("Para apps y archivos; las carpetas son las de Atolon") : ""
            options: root.info?.icons ?? []
            current: root.info?.icon
            onPicked: v => SystemLook.choose("icons", v)
        }
        SelectOption {
            title: I18n.tr("Puntero")
            options: root.info?.cursors ?? []
            current: root.info?.cursor
            onPicked: v => SystemLook.choose("cursor", v)
        }
        Option {
            title: I18n.tr("Tamaño del puntero")
            note: I18n.tr("Las apps abiertas pueden necesitar reabrirse")
            Choice {
                options: [24, 32, 48].map(v => ({ value: v, text: String(v) }))
                current: root.info?.cursorSize
                onPicked: v => SystemLook.choose("cursorsize", String(v))
            }
        }
    }

    Group {
        visible: root.info !== null
        title: I18n.tr("Texto de las apps")
        TextOption {
            title: I18n.tr("Tipografía")
            note: SystemLook.fonts ? I18n.tr("Es la de Atolon. Para elegir otra, apagá Tipografía arriba") : ""
            enabled: !SystemLook.fonts
            opacity: enabled ? 1 : 0.5
            value: root.info?.font ?? ""
            accepts: text => Qt.fontFamilies().includes(text)
            onEdited: v => SystemLook.choose("font", v)
        }
        Option {
            title: I18n.tr("Tamaño")
            Row {
                spacing: 6
                ActionButton { width: 34; text: "−"; enabled: !root.busy && root.info?.fontSize > 7; onClicked: SystemLook.choose("fontsize", String(root.info.fontSize - 1)) }
                Label { anchors.verticalCenter: parent.verticalCenter; width: 48; horizontalAlignment: Text.AlignHCenter; text: (root.info?.fontSize ?? 10) + " pt" }
                ActionButton { width: 34; text: "+"; enabled: !root.busy && root.info?.fontSize < 20; onClicked: SystemLook.choose("fontsize", String(root.info.fontSize + 1)) }
            }
        }
        TextOption {
            title: I18n.tr("Tipografía de ancho fijo")
            note: I18n.tr("Para la terminal y los editores que usan la del sistema")
            value: root.info?.mono ?? ""
            accepts: text => Qt.fontFamilies().includes(text)
            onEdited: v => SystemLook.choose("mono", v)
        }
    }
}

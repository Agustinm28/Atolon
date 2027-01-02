import QtQuick
import QtQuick.Dialogs
import Quickshell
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
    Component.onCompleted: {
        SystemLook.load();
        Live.load();
    }

    readonly property var steps: ({
        needs: I18n.tr("Instalando lo que necesita…"), download: I18n.tr("Descargando…"),
        build: I18n.tr("Compilando… Podés cerrar esta ventana"), install: I18n.tr("Instalando…")
    })

    // Interruptor o, si falta lo que usa, un botón para instalarlo.
    component Follow: Column {
        id: follow

        property string title: ""
        property string about: ""
        property bool checked: false
        // La parte de look.py y qué usa; vacías, si no necesita nada.
        property string part: ""
        property string needs: ""
        readonly property bool possible: !part || (root.can[part] ?? true)
        readonly property bool present: (root.info?.missing?.[part] ?? []).length === 0
        readonly property bool installing: SystemLook.installing && SystemLook.installingFor === part
        readonly property string failure: !present && SystemLook.installingFor === part ? SystemLook.setupError : ""
        signal toggled(bool value)

        width: parent ? parent.width : 0

        SwitchOption {
            visible: follow.possible
            title: follow.title
            note: follow.about
            enabled: !root.busy
            checked: follow.checked
            onToggled: v => follow.toggled(v)
        }
        Option {
            visible: !follow.possible
            title: follow.title
            note: follow.installing ? root.steps[SystemLook.step] ?? ""
                : follow.failure ? I18n.error(follow.failure)
                : follow.needs + (follow.present ? "" : ". " + (root.info?.system ? I18n.tr("Se instala desde acá: puede tardar varios minutos y pide la contraseña") : I18n.tr("En este sistema hay que instalarlo a mano")))
            ProgressButton {
                visible: follow.present || Boolean(root.info?.system)
                width: 120
                enabled: !SystemLook.installing && !root.busy
                opacity: enabled || running ? 1 : 0.5
                running: follow.installing
                progress: SystemLook.progress / 100
                text: follow.installing ? SystemLook.progress + " %" : follow.failure ? I18n.tr("Reintentar") : follow.present ? I18n.tr("Activar") : I18n.tr("Instalar")
                onClicked: SystemLook.install(follow.part)
            }
        }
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
                part: "shape"
                needs: I18n.tr("Usa los bordes de ventana Klassy y el estilo de apps Darkly")
                checked: SystemLook.shape
                onToggled: v => SystemLook.set(v, ["shape"])
            }
            Follow {
                title: I18n.tr("Barras de título")
                about: I18n.tr("Más livianas: sin el ícono de la app y con botones sin fondo")
                part: "header"
                needs: I18n.tr("Usa los bordes de ventana Klassy")
                checked: SystemLook.header
                onToggled: v => SystemLook.set(v, ["header"])
            }
            Follow {
                title: I18n.tr("Transparencia")
                about: I18n.tr("La de los menús, las barras y el panel lateral de las apps")
                part: "opacity"
                needs: I18n.tr("Usa el estilo de apps Darkly")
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
            height: (screenTabs.visible && !screenTabs.fits ? 42 : 0) + tabs.height + 12
            Choice {
                id: tabs
                x: 16
                y: 12
                options: [{ value: "atolon", text: "Atolon" }, { value: "system", text: I18n.tr("Sistema") }, { value: "live", text: "Live" }]
                current: root.papersTab || (Live.info?.active ? "live" : (root.info?.wallpapers ?? []).some(p => p.own && p.value === root.info.wallpaper) ? "atolon" : "system")
                onPicked: v => root.papersTab = v
            }
            // En una ventana angosta no entran los dos: baja.
            LiveScreens {
                id: screenTabs
                readonly property bool fits: tabs.width + width + 44 <= parent.width
                visible: papers.live && screens.length > 1 && !(Live.info?.shared ?? false)
                x: fits ? parent.width - width - 16 : 16
                y: fits ? 12 : 54
            }
        }
        // Sin fondos queda el botón, para cuando termine la primera descarga.
        LiveTools { id: tools; visible: papers.live && (Live.info?.installed ?? false) }
        Label {
            visible: tools.visible && tools.searching && tools.found.length === 0
            x: 16
            height: 48
            verticalAlignment: Text.AlignVCenter
            text: I18n.tr("Sin resultados")
            color: Theme.textMuted
        }
        Grid {
            id: papers
            readonly property bool own: tabs.current === "atolon"
            readonly property bool live: tabs.current === "live"
            readonly property string now: (live ? Live.view?.wallpaper : root.info?.wallpaper) ?? ""
            // Con un fondo distinto en cada pantalla, se marcan todos.
            readonly property var used: live && Live.screen < 0 ? (Live.info?.screens ?? []).map(s => s.wallpaper) : [now]
            // Tres filas, como la pestaña de Atolon.
            readonly property int few: 12
            readonly property var list: {
                if (live)
                    return tools.found;
                const every = root.info?.wallpapers ?? [];
                const all = every.filter(p => (p.own === true) === own);
                if (own)
                    return all;
                // Uno elegido a mano no está en las carpetas del sistema.
                return !now || every.some(p => p.value === now) ? all : [{ value: now, preview: now }].concat(all);
            }
            // El que está en uso siempre queda a la vista, salvo al buscar.
            readonly property var shown: {
                if (own || root.allPapers)
                    return list;
                const first = live && tools.searching ? [] : list.filter(p => used.includes(p.value));
                return first.concat(list.filter(p => !first.includes(p))).slice(0, few);
            }
            readonly property real cell: Math.floor((width - 32 - spacing * 3) / 4)
            width: parent.width
            columns: 4
            spacing: 10
            padding: 16
            topPadding: 12
            bottomPadding: 8
            visible: list.length > 0

            Repeater {
                // Al buscar u ordenar, los que siguen no se vuelven a cargar.
                model: ScriptModel { values: papers.shown; objectProp: "value" }
                Pressable {
                    id: paper
                    required property var modelData
                    readonly property bool on: papers.used.includes(modelData.value)
                    width: papers.cell
                    height: Math.round(width * 9 / 16)
                    filled: true
                    enabled: !root.busy && !Live.busy
                    onClicked: if (modelData.value !== papers.now) papers.live ? Live.choose(modelData.value) : SystemLook.choose("wallpaper", modelData.value)
                    ClippingRectangle {
                        anchors { fill: parent; margins: paper.on ? 4 : paper.hovered ? 2 : 0 }
                        radius: Math.max(0, Theme.radiusSmall - anchors.margins)
                        color: "transparent"
                        Label {
                            anchors.centerIn: parent
                            visible: paper.modelData.preview === ""
                            width: parent.width - 16
                            horizontalAlignment: Text.AlignHCenter
                            text: paper.modelData.title ?? ""
                        }
                        Image {
                            anchors.fill: parent
                            source: !paper.modelData.preview ? "" : "file://" + encodeURI(paper.modelData.preview).replace(/#/g, "%23").replace(/\?/g, "%3F")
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
        Item {
            visible: !papers.own && papers.list.length > papers.few
            width: parent.width
            height: 48
            Pressable {
                anchors.horizontalCenter: parent.horizontalCenter
                width: more.width + 28
                height: 34
                onClicked: root.allPapers = !root.allPapers
                Row {
                    id: more
                    anchors.centerIn: parent
                    spacing: 4
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.allPapers ? I18n.tr("Ver menos") : I18n.tr("Ver todos") + " (" + papers.list.length + ")"
                        color: Theme.textMuted
                    }
                    Symbol { text: root.allPapers ? "expand_less" : "expand_more"; font.pixelSize: 18; color: Theme.textMuted }
                }
            }
            Rectangle { x: 16; y: 42; width: parent.width - 32; height: 1; color: Theme.border }
        }
        Option {
            visible: !papers.live || tools.all.length > 0
            title: papers.live ? I18n.tr("Opciones") : I18n.tr("Otro fondo")
            note: papers.live ? Live.info?.active ? I18n.tr("Pausa, sonido, calidad, cambio al azar y las propias de este fondo") : I18n.tr("Primero elegí un fondo") : I18n.tr("Se aplica en todas las pantallas")
            Row {
                spacing: 8
                ActionButton {
                    visible: papers.live
                    text: I18n.tr("Abrir")
                    enabled: Live.info?.active ?? false
                    onClicked: Live.menu = true
                }
                ActionButton {
                    visible: !papers.live
                    text: I18n.tr("Elegir archivo")
                    enabled: !root.busy
                    onClicked: {
                        picker.active = true;
                        picker.item.open();
                    }
                }
            }
        }
        LiveNotes { visible: papers.live }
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

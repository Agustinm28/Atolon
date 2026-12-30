import QtQuick
import qs.components
import qs.config
import qs.platform.kde

// Menú de los fondos animados: todo lo que se configura en la ventana del plugin,
// lo de este fondo y lo general. Se abre por encima de la página.
FocusScope {
    id: root

    readonly property var options: Live.view?.options ?? ({})
    readonly property var paper: Live.paper
    readonly property var own: paper?.own ?? ({})
    readonly property bool following: (options.FollowSteamUser ?? "") !== ""
    readonly property var fits: [{ value: 0, text: I18n.tr("Entero") }, { value: 1, text: I18n.tr("Llenar") }, { value: 2, text: I18n.tr("Estirar") }]
    property string tab: "paper"

    // Las del autor se renuevan solo si cambia cuáles son: rehacerlas al mover una
    // cerraría las listas y soltaría el control que se está moviendo.
    readonly property var properties: {
        const found = {};
        for (const item of paper?.properties ?? [])
            found[item.key] = item;
        return found;
    }
    property var keys: []
    onPropertiesChanged: {
        const next = Object.keys(properties);
        if (JSON.stringify(next) !== JSON.stringify(keys))
            keys = next;
    }

    function close(): void {
        Live.menu = false;
    }
    function size(bytes: real): string {
        return bytes < 1048576 ? Math.ceil(bytes / 1024) + " kB" : Math.round(bytes / 1048576) + " MB";
    }

    focus: true
    Component.onCompleted: forceActiveFocus()
    Component.onDestruction: Live.menu = false
    Keys.onEscapePressed: close()

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.45)
        MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: root.close(); onWheel: wheel => wheel.accepted = true }
    }
    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(680, parent.width - 48)
        height: parent.height - 48
        radius: Theme.radius
        color: Qt.rgba(Theme.popup.r, Theme.popup.g, Theme.popup.b, 1)
        border.width: 1
        border.color: Theme.border
        MouseArea { anchors.fill: parent; onClicked: root.forceActiveFocus() }

        Label {
            id: title
            x: 24
            y: 20
            width: shut.x - x - 12
            text: I18n.tr("Fondo animado")
            font.pixelSize: Theme.fontSize + 6
            font.weight: Font.DemiBold
        }
        Pressable {
            id: shut
            x: parent.width - width - 14
            y: 14
            width: 34
            height: 34
            onClicked: root.close()
            Symbol { anchors.centerIn: parent; text: "close" }
        }
        Flow {
            id: head
            x: 24
            y: title.y + title.height + 14
            width: parent.width - 48
            spacing: 12
            Choice {
                options: [{ value: "paper", text: I18n.tr("Este fondo") }, { value: "general", text: I18n.tr("Todos los fondos") }]
                current: root.tab
                onPicked: v => {
                    root.tab = v;
                    scroll.contentY = 0;
                }
            }
            LiveScreens {}
        }
        Flickable {
            id: scroll
            x: 1
            y: head.y + head.height + 14
            width: parent.width - 2
            height: parent.height - y - 1
            contentHeight: body.height + 24
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Scroller { view: scroll; inset: 2 }

            Column {
                id: body
                x: 23
                width: scroll.width - 46
                spacing: 18

                Label {
                    visible: Live.error !== ""
                    width: parent.width
                    text: I18n.error(Live.error)
                    color: Theme.attention
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                }
                Loader { width: parent.width; visible: active; active: root.tab === "paper"; sourceComponent: paperView }
                Loader { width: parent.width; visible: active; active: root.tab === "general"; sourceComponent: generalView }
            }
        }
    }

    Component {
        id: paperView
        Column {
            spacing: 18

            Label {
                visible: root.paper === null
                width: parent.width
                text: root.following ? I18n.tr("El fondo lo elige Wallpaper Engine. Para cambiar sus opciones, dejá de seguirlo en Todos los fondos")
                    : Live.screen < 0 && (Live.info?.screens ?? []).length > 1 && !Live.info?.wallpaper ? I18n.tr("Cada pantalla tiene su fondo: elegí una para ver sus opciones")
                    : I18n.tr("No se pudieron leer las opciones de este fondo")
                color: Theme.textMuted
                wrapMode: Text.Wrap
                maximumLineCount: 3
            }
            Group {
                visible: root.paper !== null
                title: root.paper?.title ?? ""
                Option {
                    title: I18n.tr("Ajuste")
                    Choice { options: root.fits; current: root.own.display_mode ?? root.options.DisplayMode; onPicked: v => Live.setOwn("display_mode", v) }
                }
                SwitchOption {
                    title: I18n.tr("Sonido")
                    note: root.own.mute_audio === false ? I18n.tr("Suena en cada pantalla que muestra este fondo") : ""
                    checked: !(root.own.mute_audio ?? root.options.MuteAudio ?? true)
                    onToggled: v => Live.setOwn("mute_audio", !v)
                }
                LiveNumber {
                    visible: !(root.own.mute_audio ?? root.options.MuteAudio ?? true)
                    title: I18n.tr("Volumen")
                    unit: I18n.tr(" %")
                    step: 5
                    saved: root.own.volume ?? root.options.Volume ?? 100
                    onPicked: v => Live.setOwn("volume", v)
                }
                LiveSpeed {
                    speed: root.own.speed ?? root.options.Speed ?? 1
                    onPicked: v => Live.setOwn("speed", v)
                }
                SwitchOption {
                    title: I18n.tr("Favorito")
                    note: I18n.tr("El cambio al azar puede limitarse a los favoritos")
                    checked: root.paper?.favorite ?? false
                    onToggled: v => Live.change(["favorite", String(v)])
                }
                Option {
                    title: I18n.tr("Volver a lo general")
                    note: I18n.tr("Lo que se cambia acá vale solo para este fondo")
                    ActionButton {
                        text: I18n.tr("Restablecer")
                        enabled: Object.values(root.own).some(v => v !== null)
                        onClicked: Live.change(["reset", "own"])
                    }
                }
                Option {
                    visible: /^\d+$/.test(root.paper?.id ?? "")
                    title: I18n.tr("Página en Steam")
                    ActionButton { text: I18n.tr("Abrir"); onClicked: Qt.openUrlExternally("https://steamcommunity.com/sharedfiles/filedetails/?id=" + root.paper.id) }
                }
            }
            Group {
                visible: root.keys.length > 0
                title: I18n.tr("Propias de este fondo")
                Repeater {
                    model: root.keys
                    LiveProperty {
                        required property string modelData
                        info: root.properties[modelData] ?? null
                    }
                }
                Option {
                    title: I18n.tr("Volver a las del autor")
                    ActionButton { text: I18n.tr("Restablecer"); onClicked: Live.change(["reset", "properties"]) }
                }
            }
        }
    }

    Component {
        id: generalView
        Column {
            spacing: 18

            Group {
                title: I18n.tr("Pausa")
                SelectOption {
                    title: I18n.tr("Pausar")
                    note: I18n.tr("En pausa casi no gasta. Cada pantalla va por su cuenta")
                    options: [
                        { value: 4, text: I18n.tr("Con una ventana en uso o maximizada") },
                        { value: 1, text: I18n.tr("Con cualquier ventana abierta") },
                        { value: 2, text: I18n.tr("Con una ventana maximizada") },
                        { value: 3, text: I18n.tr("Con una ventana en uso") },
                        { value: 5, text: I18n.tr("Solo a pantalla completa") },
                        { value: 0, text: I18n.tr("Nunca") }
                    ]
                    current: root.options.PauseMode
                    onPicked: v => Live.set("PauseMode", v)
                }
                SwitchOption {
                    title: I18n.tr("Solo por las ventanas de su pantalla")
                    note: I18n.tr("Una ventana en otra pantalla no lo pausa")
                    checked: root.options.PauseFilterByScreen ?? false
                    onToggled: v => Live.set("PauseFilterByScreen", v)
                }
                SwitchOption {
                    title: I18n.tr("Pausar con batería")
                    checked: root.options.PauseOnBatPower ?? false
                    onToggled: v => Live.set("PauseOnBatPower", v)
                }
                LiveNumber {
                    title: I18n.tr("Pausar con poca batería")
                    note: I18n.tr("Cuando queda menos que esto")
                    unit: I18n.tr(" %")
                    zero: I18n.tr("Nunca")
                    saved: root.options.PauseBatPercent ?? 0
                    onPicked: v => Live.set("PauseBatPercent", v)
                }
                SwitchOption {
                    title: I18n.tr("Pausar con GameMode")
                    note: I18n.tr("Mientras un juego lo tenga activado")
                    checked: root.options.PauseOnGamemode ?? false
                    onToggled: v => Live.set("PauseOnGamemode", v)
                }
                TextOption {
                    title: I18n.tr("Espera para seguir")
                    note: I18n.tr("Milisegundos desde que termina la pausa, de 1 a 60000")
                    fieldWidth: 90
                    value: String(root.options.ResumeTime ?? "")
                    accepts: text => /^\d{1,5}$/.test(text) && Number(text) >= 1 && Number(text) <= 60000
                    onEdited: v => Live.set("ResumeTime", Number(v))
                }
            }

            Group {
                title: I18n.tr("Imagen")
                Option {
                    title: I18n.tr("Ajuste")
                    Choice { options: root.fits; current: root.options.DisplayMode; onPicked: v => Live.set("DisplayMode", v) }
                }
                LiveSpeed {
                    speed: root.options.Speed ?? 1
                    onPicked: v => Live.set("Speed", v)
                }
                LiveNumber {
                    title: I18n.tr("Límite de cuadros por segundo")
                    note: I18n.tr("Para escenas y fondos web. Los videos van a los suyos")
                    from: 5
                    to: 60
                    saved: root.options.Fps ?? 15
                    onPicked: v => Live.set("Fps", v)
                }
                SwitchOption {
                    title: I18n.tr("El mismo en todas las pantallas")
                    note: I18n.tr("Comparten el fondo y el cambio al azar")
                    checked: Live.info?.shared ?? false
                    onToggled: v => Live.set("Shared", v)
                }
                SwitchOption {
                    title: I18n.tr("Extender entre pantallas")
                    note: I18n.tr("Cada una muestra su parte. Gasta más: todas dibujan la imagen entera")
                    checked: root.options.SpanScreens ?? false
                    onToggled: v => Live.set("SpanScreens", v)
                }
                SwitchOption {
                    title: I18n.tr("Responder al mouse")
                    note: I18n.tr("En los fondos que reaccionan al puntero")
                    checked: root.options.MouseInput ?? false
                    onToggled: v => Live.set("MouseInput", v)
                }
            }

            Group {
                title: I18n.tr("Sonido")
                SwitchOption {
                    title: I18n.tr("Silenciar todos")
                    note: I18n.tr("También los que tienen su propio sonido activado")
                    checked: Live.info?.muteAll ?? false
                    onToggled: v => Live.set("MuteAll", v)
                }
                SwitchOption {
                    title: I18n.tr("Sonido")
                    note: Live.screen < 0 ? I18n.tr("Suena solo el de la pantalla principal") : ""
                    checked: root.options.MuteAudio === false
                    onToggled: v => Live.set("MuteAudio", !v)
                }
                LiveNumber {
                    visible: root.options.MuteAudio === false
                    title: I18n.tr("Volumen")
                    unit: I18n.tr(" %")
                    step: 5
                    saved: root.options.Volume ?? 100
                    onPicked: v => Live.set("Volume", v)
                }
            }

            Group {
                title: I18n.tr("Cambio de fondo")
                SelectOption {
                    title: I18n.tr("Seguir a Wallpaper Engine")
                    note: (Live.info?.profiles ?? []).length > 0 ? I18n.tr("Usa el fondo elegido ahí; el cambio al azar queda en pausa") : I18n.tr("Necesita Wallpaper Engine instalado y abierto alguna vez")
                    options: [{ value: "", text: I18n.tr("No") }].concat((Live.info?.profiles ?? []).map(name => ({ value: name, text: name })))
                    current: root.options.FollowSteamUser ?? ""
                    onPicked: v => Live.set("FollowSteamUser", v)
                }
                SwitchOption {
                    title: I18n.tr("Cambiar al azar")
                    enabled: !root.following
                    opacity: enabled ? 1 : 0.5
                    checked: root.options.RandomizeWallpaper ?? false
                    onToggled: v => Live.set("RandomizeWallpaper", v)
                }
                Column {
                    visible: (root.options.RandomizeWallpaper ?? false) && !root.following
                    width: parent.width
                    TextOption {
                        title: I18n.tr("Cada cuántos minutos")
                        fieldWidth: 90
                        value: String(root.options.SwitchTimer ?? "")
                        accepts: text => /^\d{1,5}$/.test(text) && Number(text) >= 1 && Number(text) <= 43200
                        onEdited: v => Live.set("SwitchTimer", Number(v))
                    }
                    SwitchOption {
                        title: I18n.tr("No cambiar en pausa")
                        checked: root.options.NoRandomWhilePaused ?? false
                        onToggled: v => Live.set("NoRandomWhilePaused", v)
                    }
                    ExpandRow {
                        icon: "filter_list"
                        title: I18n.tr("Qué fondos entran")
                        LiveFilters {}
                    }
                }
            }

            Group {
                title: I18n.tr("Videos")
                SelectOption {
                    readonly property bool possible: Live.info?.resizes ?? false
                    title: I18n.tr("Resolución")
                    note: !possible ? I18n.tr("Para achicarlos hace falta ffmpeg. Instalá el paquete ffmpeg (en Fedora, ffmpeg-free) y volvé a abrir la configuración")
                        : Live.copying ? I18n.tr("Preparando una copia más chica… ") + Live.copied + " %"
                        : Live.copyError ? I18n.error(Live.copyError)
                        : I18n.tr("Más chicos gastan menos memoria y placa de video. Usa una copia: el original no se toca")
                    // El aviso se tiene que poder leer: solo se atenúa el botón.
                    locked: !possible
                    options: [
                        { value: "original", text: I18n.tr("La original") },
                        { value: "screen", text: I18n.tr("La de cada pantalla") },
                        { value: "1440", text: "1440p" },
                        { value: "1080", text: "1080p" }
                    ]
                    // Sin ffmpeg se ve el original, aunque se haya elegido otra.
                    current: possible ? root.options.Size : "original"
                    onPicked: v => Live.set("Size", v)
                }
                Option {
                    title: I18n.tr("Reproductor")
                    Choice { options: [{ value: 0, text: "QtMultimedia" }, { value: 1, text: "Mpv" }]; current: root.options.VideoBackend; onPicked: v => Live.set("VideoBackend", v) }
                }
                Option {
                    visible: root.options.VideoBackend === 1
                    title: I18n.tr("Decodificación")
                    note: I18n.tr("Automática usa la placa de video; Por software, el procesador")
                    Choice { options: [{ value: "auto", text: I18n.tr("Automática") }, { value: "no", text: I18n.tr("Por software") }]; current: root.options.MpvHwdec; onPicked: v => Live.set("MpvHwdec", v) }
                }
                SwitchOption {
                    visible: root.options.VideoBackend === 1
                    title: I18n.tr("Mostrar datos de Mpv")
                    checked: root.options.MpvStats ?? false
                    onToggled: v => Live.set("MpvStats", v)
                }
            }

            Group {
                title: I18n.tr("Escenas")
                SwitchOption {
                    title: I18n.tr("Guardar las capas quietas")
                    note: I18n.tr("Las dibuja una sola vez y gasta menos. Apagalo si un fondo se ve mal")
                    checked: root.options.SceneCachePasses ?? false
                    onToggled: v => Live.set("SceneCachePasses", v)
                }
                SwitchOption {
                    title: I18n.tr("Compartir la placa de video entre pantallas")
                    note: I18n.tr("Usa menos memoria de video. Se nota al volver a cargar el fondo")
                    checked: root.options.ShareGpuContext ?? false
                    onToggled: v => Live.set("ShareGpuContext", v)
                }
                SwitchOption {
                    title: I18n.tr("Copiar la escena entre pantallas")
                    note: I18n.tr("La dibuja una vez si es la misma en todas, salvo que responda al puntero. Se nota al volver a cargar el fondo")
                    checked: root.options.MirrorScene ?? false
                    onToggled: v => Live.set("MirrorScene", v)
                }
                Option {
                    title: I18n.tr("Caché de sombreadores")
                    note: root.paper?.shaders ? root.paper.shaders + " · " + root.size(root.paper.shadersSize) : I18n.tr("Todavía no hay")
                    ActionButton { text: I18n.tr("Mostrar"); enabled: (root.paper?.shaders ?? "") !== ""; onClicked: Qt.openUrlExternally("file://" + root.paper.shaders) }
                }
            }
        }
    }
}

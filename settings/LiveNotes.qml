import QtQuick
import qs.components
import qs.config
import qs.platform.kde

// Pie de los fondos animados: qué hace falta y de quién es el plugin.
Column {
    id: root

    readonly property bool ready: Live.info?.installed ?? false
    readonly property bool empty: (Live.info?.wallpapers ?? []).length === 0
    readonly property bool possible: (Live.info?.system ?? "") !== ""
    readonly property string error: Live.installing || Live.busy ? "" : Live.error || (ready ? "" : Live.setupError)
    readonly property var steps: ({
        needs: I18n.tr("Instalando lo que necesita…"), download: I18n.tr("Descargando…"),
        build: I18n.tr("Compilando… Podés cerrar esta ventana"), install: I18n.tr("Instalando…")
    })

    width: parent ? parent.width : 0

    Option {
        visible: Live.info !== null && !root.ready
        title: I18n.tr("Falta el plugin de fondos animados")
        note: Live.installing ? root.steps[Live.step] ?? ""
            : root.possible ? I18n.tr("Muestra los fondos de Wallpaper Engine, una app paga de Steam. Se descarga y se compila en esta PC: puede tardar varios minutos y pide la contraseña")
            : I18n.tr("Muestra los fondos de Wallpaper Engine, una app paga de Steam. En este sistema hay que instalarlo a mano")
        ProgressButton {
            visible: root.possible || Live.installing
            width: 120
            running: Live.installing
            progress: Live.progress / 100
            text: Live.installing ? Live.progress + " %" : Live.setupError ? I18n.tr("Reintentar") : I18n.tr("Instalar")
            onClicked: Live.install()
        }
    }
    Option {
        visible: root.ready && root.empty
        title: I18n.tr("No hay fondos animados")
        note: I18n.tr("Aparecen acá los fondos de Wallpaper Engine a los que te suscribís en Steam")
        ActionButton { text: I18n.tr("Volver a buscar"); onClicked: Live.load() }
    }
    Label {
        visible: root.error !== ""
        x: 16
        width: parent.width - 32
        topPadding: 4
        bottomPadding: 8
        text: I18n.error(root.error)
        color: Theme.attention
        wrapMode: Text.Wrap
        maximumLineCount: 3
    }
    Item {
        width: parent.width
        height: 44
        Pressable {
            x: 16
            y: 4
            width: badge.width + 20
            height: 28
            radius: height / 2
            filled: true
            onClicked: Qt.openUrlExternally(Live.site)
            Row {
                id: badge
                anchors.centerIn: parent
                spacing: 6
                Symbol { anchors.verticalCenter: parent.verticalCenter; text: "extension"; font.pixelSize: 16; color: Theme.textMuted }
                Label { anchors.verticalCenter: parent.verticalCenter; text: "Powered by wallpaper-engine-kde-plugin"; font.pixelSize: Theme.fontSize - 1; color: Theme.textMuted }
            }
            // Solo cambia el puntero: los clics siguen hasta el botón.
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; cursorShape: Qt.PointingHandCursor }
        }
    }
}

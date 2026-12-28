import QtQuick
import qs.components
import qs.config
import qs.services

Column {
    id: root

    width: parent ? parent.width : 0
    spacing: 20
    Component.onCompleted: Updates.refresh()

    readonly property var steps: ({
        check: I18n.tr("Buscando versiones nuevas…"),
        download: I18n.tr("Descargando…"),
        install: I18n.tr("Instalando…"),
        restart: I18n.tr("Reiniciando la barra…")
    })

    Group {
        title: I18n.tr("Versión")
        Option {
            title: Updates.current || I18n.tr("Sin número de versión")
            note: Updates.busy ? root.steps[Updates.step] ?? ""
                : Updates.available ? I18n.tr("Hay una versión nueva: ") + Updates.news[0].version
                : Updates.everChecked ? I18n.tr("Es la más nueva. Última búsqueda: ") + Updates.checked.toLocaleString(I18n.locale, "d MMM, HH:mm")
                : I18n.tr("Todavía no se buscaron versiones nuevas")
            ActionButton { text: I18n.tr("Buscar ahora"); enabled: !Updates.busy; onClicked: Updates.run("check") }
        }
        SwitchOption {
            title: I18n.tr("Buscar automáticamente")
            note: I18n.tr("Consulta a GitHub una vez por día y avisa. Nunca instala nada por su cuenta")
            checked: Config.updates.auto
            onToggled: v => Config.updates.auto = v
        }
        Label {
            visible: Updates.error !== "" && !Updates.busy
            x: 16
            width: parent.width - 32
            bottomPadding: 12
            text: I18n.error(Updates.error)
            color: Theme.attention
            wrapMode: Text.Wrap
            maximumLineCount: 5
        }
    }

    Group {
        visible: Updates.available
        title: I18n.tr("Novedades")
        Option {
            title: I18n.tr("Actualizar a ") + (Updates.news[0]?.version ?? "")
            note: Updates.kind === "package" ? I18n.tr("Atolon se instaló como paquete. En la carpeta de su PKGBUILD: ") + "makepkg -si"
                : Updates.kind === "repository" ? I18n.tr("Atolon corre desde su repositorio, que no se toca. Para actualizarlo ahí: ") + "git pull"
                : I18n.tr("Reinicia la barra. Tus apps siguen abiertas y tus ajustes se conservan")
            ActionButton {
                visible: Updates.kind === "installed"
                text: I18n.tr("Actualizar")
                enabled: !Updates.busy
                onClicked: Updates.run("install")
            }
        }
        Column {
            x: 16
            width: parent.width - 32
            spacing: 10
            bottomPadding: 14
            Repeater {
                model: Updates.news
                Column {
                    required property var modelData
                    width: parent.width
                    spacing: 3
                    Label { visible: Updates.news.length > 1; text: parent.modelData.version; color: Theme.textMuted }
                    Repeater {
                        model: parent.modelData.notes
                        Label { required property string modelData; width: parent.width; text: "•  " + modelData; wrapMode: Text.Wrap; maximumLineCount: 6 }
                    }
                }
            }
        }
    }

    Group {
        visible: Updates.previous !== ""
        title: I18n.tr("Versión anterior")
        Option {
            title: Updates.previous
            note: I18n.tr("Se guardó al actualizar, por si la nueva te da problemas")
            ConfirmButton { label: I18n.tr("Volver a esta"); enabled: !Updates.busy; onConfirmed: Updates.run("rollback") }
        }
    }

    ReportGroup {}
}

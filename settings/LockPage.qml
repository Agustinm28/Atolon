import QtQuick
import QtQuick.Dialogs
import qs.components
import qs.config
import qs.platform.kde

Column {
    id: root

    width: parent ? parent.width : 0
    spacing: 20

    Group {
        title: I18n.tr("Pantalla de bloqueo")
        SwitchOption {
            title: I18n.tr("Usar la de Atolon")
            note: Lock.enabled && Lock.pending ? I18n.tr("Lista. Se usa desde la próxima vez que inicies sesión")
                : I18n.tr("Plasma sigue bloqueando y comprobando la contraseña. Al apagarla, vuelve la de Plasma")
            checked: Lock.enabled
            onToggled: v => Lock.set(v)
        }
        Option {
            title: I18n.tr("Vista previa")
            note: I18n.tr("Ocupa la pantalla 15 segundos y se cierra sola, sin bloquear la sesión")
            ActionButton {
                text: I18n.tr("Ver")
                enabled: !Lock.previewing
                onClicked: Lock.preview()
            }
        }
        Label {
            visible: Lock.error !== ""
            x: 16
            width: parent.width - 32
            bottomPadding: 12
            text: I18n.tr("No se pudo completar: ") + I18n.error(Lock.error)
            color: Theme.attention
            wrapMode: Text.Wrap
            maximumLineCount: 4
        }
    }

    // El selector se crea al usarlo: carga el diálogo de archivos del sistema.
    Loader {
        id: picker
        active: false
        sourceComponent: FileDialog {
            title: I18n.tr("Elegir el fondo del bloqueo")
            nameFilters: [I18n.tr("Imágenes (*.png *.jpg *.jpeg *.webp *.avif *.jxl)")]
            onAccepted: Config.lock.wallpaper = decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, ""))
        }
    }

    Group {
        title: I18n.tr("Fondo")
        Option {
            title: I18n.tr("Imagen")
            note: Config.lock.wallpaper || I18n.tr("La misma del escritorio")
            Row {
                spacing: 8
                ActionButton { visible: Config.lock.wallpaper !== ""; text: I18n.tr("Usar la del escritorio"); onClicked: Config.lock.wallpaper = "" }
                ActionButton { text: I18n.tr("Elegir archivo"); onClicked: { picker.active = true; picker.item.open(); } }
            }
        }
        SwitchOption {
            title: I18n.tr("Desenfocar al pedir la contraseña")
            checked: Config.lock.blur
            onToggled: v => Config.lock.blur = v
        }
    }

    Group {
        title: I18n.tr("Qué se ve")
        TextOption {
            title: I18n.tr("Formato de la hora")
            note: I18n.tr("Vacío: el mismo de la barra")
            placeholder: Config.clock.time
            value: Config.lock.time
            onEdited: v => Config.lock.time = v.trim()
        }
        SwitchOption { title: I18n.tr("Fecha"); checked: Config.lock.date; onToggled: v => Config.lock.date = v }
        SwitchOption { title: I18n.tr("Foto de usuario"); note: I18n.tr("Sin foto, muestra la inicial"); checked: Config.lock.avatar; onToggled: v => Config.lock.avatar = v }
        SwitchOption { title: I18n.tr("Música en reproducción"); note: I18n.tr("Con sus controles, sin desbloquear"); checked: Config.lock.media; onToggled: v => Config.lock.media = v }
        SwitchOption { title: I18n.tr("Suspender y cambiar de usuario"); checked: Config.lock.actions; onToggled: v => Config.lock.actions = v }
    }
}

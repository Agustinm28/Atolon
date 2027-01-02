import QtQuick
import QtQuick.Dialogs
import qs.components
import qs.config
import qs.platform.kde

Column {
    id: root

    width: parent ? parent.width : 0
    spacing: 20
    Component.onCompleted: Login.check()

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

    Group {
        title: I18n.tr("Inicio de sesión")
        enabled: !Login.busy
        Option {
            id: setup
            readonly property bool possible: Login.installed || Login.system !== ""
            visible: !Login.available && !Login.enabled
            title: I18n.tr("Usar el de Atolon")
            note: Login.busy ? I18n.tr("Aplicando los cambios…")
                : possible ? I18n.tr("Usa SDDM en lugar del inicio de sesión actual, que vuelve al apagarlo. Pide la contraseña de administrador y se ve al reiniciar")
                : I18n.tr("Necesita SDDM, y este sistema usa otro inicio de sesión") + ". " + I18n.tr("En este sistema hay que instalarlo a mano")
            ActionButton {
                visible: setup.possible
                enabled: !Login.busy
                text: Login.installed ? I18n.tr("Activar") : I18n.tr("Instalar")
                onClicked: Login.set(true)
            }
        }
        SwitchOption {
            visible: Login.available || Login.enabled
            title: I18n.tr("Usar el de Atolon")
            note: Login.busy ? I18n.tr("Aplicando los cambios…")
                : Login.pending ? I18n.tr("Listo. Se ve la próxima vez que reinicies")
                : I18n.tr("Pide la contraseña de administrador. SDDM sigue comprobando la tuya, y al apagarlo vuelve el que había")
            checked: Login.enabled
            onToggled: v => Login.set(v)
        }
        Option {
            visible: Login.available && Login.enabled && Login.stale
            title: I18n.tr("Hay cambios sin aplicar")
            note: I18n.tr("El inicio de sesión guarda una copia del aspecto. Actualizarla pide la contraseña de administrador")
            ActionButton { text: I18n.tr("Actualizar"); enabled: !Login.busy; onClicked: Login.set(true) }
        }
        Option {
            visible: Login.available
            title: I18n.tr("Vista previa")
            note: I18n.tr("Ocupa la pantalla 15 segundos y se cierra sola. No comprueba la contraseña")
            ActionButton { text: I18n.tr("Ver"); enabled: !Login.previewing; onClicked: Login.preview() }
        }
        SwitchOption {
            title: I18n.tr("Mostrar el fondo mientras carga el escritorio")
            note: I18n.tr("Reemplaza la pantalla de carga de Plasma, para no esperar en negro. No pide contraseña")
            checked: Login.splash
            onToggled: v => Login.setSplash(v)
        }
        Label {
            visible: Login.error !== "" && !Login.busy
            x: 16
            width: parent.width - 32
            bottomPadding: 12
            text: I18n.tr("No se pudo completar: ") + I18n.error(Login.error)
            color: Theme.attention
            wrapMode: Text.Wrap
            maximumLineCount: 4
        }
    }

    Group {
        title: I18n.tr("Permisos de administrador")
        SwitchOption {
            title: I18n.tr("Pedir la contraseña con la ventana de Atolon")
            note: I18n.tr("El sistema la sigue comprobando. Si Atolon se cierra, vuelve la ventana de Plasma")
            checked: Config.authorization.enabled
            onToggled: v => Config.authorization.enabled = v
        }
    }

    // El selector se crea al usarlo: carga el diálogo de archivos del sistema.
    Loader {
        id: picker
        active: false
        sourceComponent: FileDialog {
            title: I18n.tr("Elegir el fondo del bloqueo y el inicio")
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
        SwitchOption { title: I18n.tr("Música en reproducción"); note: I18n.tr("Solo en el bloqueo, con sus controles"); checked: Config.lock.media; onToggled: v => Config.lock.media = v }
        SwitchOption { title: I18n.tr("Suspender y cambiar de usuario"); note: I18n.tr("Solo en el bloqueo"); checked: Config.lock.actions; onToggled: v => Config.lock.actions = v }
    }
}

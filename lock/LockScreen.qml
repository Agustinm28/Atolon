import QtQuick
import org.kde.kscreenlocker as ScreenLocker
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.plasma.private.sessions
import org.kde.plasma.workspace.components as PW
import "Settings.js" as Settings

// Pantalla de bloqueo. Plasma la carga, bloquea la sesión y comprueba la
// contraseña; acá solo se conecta eso con LockView. Corre en el proceso del
// bloqueo, sin nada del resto de Atolon: si falla al cargar, Plasma usa la suya.
Item {
    id: root

    // Las escribe Plasma.
    property bool viewVisible: false
    property bool locked: false

    implicitWidth: 800
    implicitHeight: 600

    SessionManagement {
        id: session
        onAboutToSuspend: view.clear()
    }
    KeyboardIndicator.KeyState { id: caps; key: Qt.Key_CapsLock }
    PW.KeyboardLayoutSwitcher { id: layouts; visible: false }

    ScreenLocker.ActiveScreenMonitor {
        lockscreenState: ScreenLocker.LockscreenState
        window: root.Window.window
        onActiveChanged: if (!active) view.awake = false
    }

    // Formas de desbloquear: contraseña y las que agregue el sistema.
    Repeater {
        id: methods
        model: ScreenLocker.AuthenticatorModel
        Item {
            required property int type
            required property bool passwordField
            required property bool expectingPrompt
            required property bool showPrompt
            required property bool functional
            required property string tooltip
            readonly property bool current: authenticator.authenticator === type
            function choose(): void {
                authenticator.authenticator = type;
                view.passwordField = passwordField;
                view.expectingPrompt = expectingPrompt;
                view.showPrompt = showPrompt;
                view.message = "";
            }
            Component.onCompleted: if (current) choose()
        }
    }

    LockView {
        id: view
        anchors.fill: parent
        settings: Settings.data
        auth: authenticator
        userName: kscreenlocker_userName
        userImage: kscreenlocker_userImage
        capsLock: caps.locked
        actions: [
            layouts.hasMultipleKeyboardLayouts ? { icon: "keyboard", text: layouts.layoutNames.shortName || layouts.layoutNames.longName, run: () => layouts.keyboardLayout.switchToNextLayout() } : null,
            session.canSwitchUser && settings.options.actions ? { icon: "group", text: settings.texts.switchUser, run: () => session.switchUser() } : null,
            session.canSuspend && settings.options.actions ? { icon: "bedtime", text: settings.texts.suspend, run: () => session.suspend() } : null
        ].filter(a => a)
        fingerprint: (authenticator.authenticatorTypes & ScreenLocker.Authenticator.Fingerprint) !== 0
        smartcard: (authenticator.authenticatorTypes & ScreenLocker.Authenticator.Smartcard) !== 0
        methods: methods.count > 1 ? Array.from({ length: methods.count }, (_, i) => methods.itemAt(i)).filter(m => m) : []
    }

    LockOsd {
        settings: Settings.data
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 96
    }
}

import QtQuick
import "Settings.js" as Settings

// Inicio de sesión: un tema de SDDM con el aspecto del bloqueo. SDDM comprueba la
// contraseña; acá solo se le pasa. login.py junta estos archivos con LockView.
// Si algo falla al cargar, SDDM muestra su pantalla integrada.
Item {
    id: root

    readonly property var settings: Settings.data
    property int userIndex: Math.max(0, userModel.lastIndex)
    property int sessionIndex: Math.max(0, sessionModel.lastIndex)
    // Otro usuario, que no figura en la lista.
    property bool other: false
    readonly property var user: users.items[userIndex] ?? null

    width: 800
    height: 600

    // La fuente elegida puede no estar instalada para todo el sistema.
    Instantiator {
        model: root.settings.fonts ?? []
        delegate: FontLoader { required property string modelData; source: Qt.resolvedUrl(modelData) }
    }

    component Rows: Instantiator {
        property var items: []
        function collect(): void { items = Array.from({ length: count }, (_, i) => objectAt(i)).filter(o => o); }
        onObjectAdded: Qt.callLater(collect)
        onObjectRemoved: Qt.callLater(collect)
        Component.onCompleted: collect()
    }
    Rows {
        id: users
        model: userModel
        delegate: QtObject {
            required property string name
            required property string realName
            required property string icon
            required property bool needsPassword
            readonly property string title: realName || name
            // La imagen que SDDM usa para quien no tiene foto.
            readonly property string face: /\/faces\/\.face\.icon$/.test(icon) ? "" : icon.replace(/^file:\/\//, "")
        }
    }
    Rows {
        id: sessions
        model: sessionModel
        delegate: QtObject { required property string name }
    }

    // Lo que LockView espera del verificador.
    QtObject {
        id: gate
        property bool waiting: false
        property bool done: false
        readonly property bool unlocked: false
        readonly property bool hadPrompt: true
        readonly property bool inPasswordDelay: waiting
        property string prompt: ""
        property string promptForSecret: ""
        property string infoMessage: ""
        property string errorMessage: ""
        signal failed(int kind)
        signal succeeded
        signal noninteractiveError(int kind, var reader)
        function startAuthenticating(): void {}
        function stopAuthenticating(): void {}
        function respond(password: string): void {
            if (waiting || done)
                return;
            waiting = true;
            patience.restart();
            sddm.login(view.askName ? view.typedName : root.user.name, password, root.sessionIndex);
        }
    }
    // Por si SDDM no contesta, para no dejar el campo trabado.
    Timer { id: patience; interval: 30000; onTriggered: { view.clear(); gate.waiting = false; } }

    Connections {
        target: sddm
        ignoreUnknownSignals: true
        function onLoginFailed() {
            if (!gate.waiting)
                return;
            patience.stop();
            // Lo escrito mientras tanto era para el intento anterior.
            view.clear();
            gate.waiting = false;
            gate.failed(0);
        }
        function onLoginSucceeded() {
            patience.stop();
            // SDDM cierra esta pantalla enseguida: queda el fondo hasta el final.
            gate.done = true;
        }
        function onInformationMessage(message) { view.say(message); }
    }

    LockView {
        id: view
        anchors.fill: parent
        settings: root.settings
        auth: gate
        // En los demás monitores aparece al usarlos.
        idles: !primaryScreen
        Component.onCompleted: if (primaryScreen) wake()

        askName: root.other || users.items.length === 0
        allowEmpty: root.user !== null && !askName && !root.user.needsPassword
        userName: askName ? "" : root.user?.title ?? ""
        userImage: askName ? "" : root.user?.face ?? ""
        capsLock: keyboard.capsLock

        readonly property var people: users.items.map((u, i) => ({ text: u.title, current: !askName && i === root.userIndex, run: () => { root.other = false; root.userIndex = i; view.clear(); } }))
            .concat(users.items.length > 0 ? [{ text: settings.texts.other, current: askName, run: () => { root.other = true; view.clear(); } }] : [])
        actions: [
            users.items.length > 0 ? { icon: "person", text: users.items.length > 1 ? settings.texts.user : "", items: people } : null,
            sessions.items.length > 1 ? {
                icon: "desktop_windows", text: sessions.items[root.sessionIndex]?.name ?? "",
                items: sessions.items.map((s, i) => ({ text: s.name, current: i === root.sessionIndex, run: () => root.sessionIndex = i }))
            } : null,
            keyboard.layouts.length > 1 ? { icon: "keyboard", text: (keyboard.layouts[keyboard.currentLayout]?.shortName ?? "").toUpperCase(), run: () => keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length } : null,
            sddm.canSuspend ? { icon: "bedtime", ask: { title: settings.texts.askSuspend, yes: settings.texts.suspend }, run: () => sddm.suspend() } : null,
            sddm.canReboot ? { icon: "restart_alt", ask: { title: settings.texts.askReboot, yes: settings.texts.reboot }, run: () => sddm.reboot() } : null,
            sddm.canPowerOff ? { icon: "power_settings_new", ask: { title: settings.texts.askPowerOff, yes: settings.texts.powerOff }, run: () => sddm.powerOff() } : null
        ].filter(a => a)
    }

    // El teclado iría al último monitor que aparece, y no al que muestra el campo.
    Loader {
        id: focusing
        source: "Focus.qml"
        onLoaded: item.used = Qt.binding(() => primaryScreen || view.awake)
    }

    // Sin un panel propio, Qt abre su teclado en pantalla al enfocar un campo y tapa todo.
    // Si el módulo no está instalado, tampoco hay teclado que evitar.
    Loader { source: "Keyboard.qml" }
}

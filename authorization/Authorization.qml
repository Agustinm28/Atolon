import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.platform.kde
import qs.services

// Recibe los pedidos de autorización del sistema en lugar de Plasma. La contraseña la
// comprueba el sistema: acá solo se escribe.
Scope {
    id: root

    readonly property bool enabled: Config.authorization.enabled
    property bool ready: false
    property int tries: 0
    // Se prendió a mano: solo entonces vale la pena avisar que no se pudo.
    property bool asked: false
    readonly property var agent: link.item

    onEnabledChanged: {
        asked = enabled;
        tries = 0;
        ready = false;
        again.stop();
        keeper.running = enabled;
    }
    Component.onCompleted: {
        asked = false;
        keeper.running = enabled;
    }

    // Cortarlo le devuelve el lugar a Plasma.
    function release(): void {
        ready = false;
        keeper.running = false;
        if (!enabled)
            return;
        if (++tries < 3) {
            again.start();
            return;
        }
        console.warn("No se pudieron recibir los pedidos de autorización; sigue Plasma");
        if (asked)
            Quickshell.execDetached(["notify-send", "--app-name=Atolon", "--icon=" + Quickshell.shellPath("assets/atolon.svg"),
                I18n.tr("No se pudo usar la ventana de autorización de Atolon"), I18n.tr("Sigue la de Plasma")]);
    }

    Process {
        id: keeper
        command: ["sh", Quickshell.shellPath("platform/kde/authorization.sh")]
        stdinEnabled: true
        stdout: SplitParser { onRead: line => { if (line === "ready") root.ready = true; } }
        onExited: if (root.enabled && !again.running && running === false && root.tries < 3) root.release()
    }
    Timer { id: again; interval: 1000; onTriggered: keeper.running = root.enabled }

    LazyLoader {
        id: link
        active: root.enabled && root.ready
        source: Quickshell.shellPath("platform/kde/PolkitLink.qml")
    }
    Timer {
        interval: 3000
        running: root.ready && !(root.agent?.isRegistered ?? false)
        onTriggered: root.release()
    }

    // El pedido en curso, si hay.
    readonly property var flow: agent?.flow ?? null
    readonly property bool asking: flow !== null && !flow.isCompleted
    property string screen: ""
    onAskingChanged: {
        if (!asking)
            return;
        ShellState.closeAll();
        Quickshell.execDetached(["python3", "-B", Quickshell.shellPath("platform/kde/sound.py"), "dialog-warning-auth"]);
        screen = "";
        Desktop.withActiveOutput(name => screen = name);
    }
    LazyLoader {
        active: root.asking
        AuthorizationPanel { flow: root.flow; activeScreen: root.screen }
    }
}

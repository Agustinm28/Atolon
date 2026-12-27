import QtQuick
import org.kde.plasma.workspace.dbus as DBus

// Avisa cuándo se usan las teclas de volumen. Plasma las atiende y cambia el
// volumen; esto solo escucha, también cuando ya está en el máximo o el mínimo.
Item {
    id: root

    // `microphone`: la tecla es la del micrófono y no la de la salida.
    signal pressed(bool microphone)

    function handle(action: string): void {
        if (/^(increase|decrease)_volume|^mute$/.test(action))
            pressed(false);
        else if (/^(increase|decrease)_microphone_volume|^mic_mute$/.test(action))
            pressed(true);
    }

    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: "org.kde.kglobalaccel"
        path: "/component/kmix"
        iface: "org.kde.kglobalaccel.Component"
        // Plasma antepone "dbus" al nombre de cada señal.
        function dbusglobalShortcutPressed(component, action, time) { root.handle(String(action)); }
        function dbusglobalShortcutRepeated(component, action, time) { root.handle(String(action)); }
    }
}

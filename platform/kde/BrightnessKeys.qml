import QtQuick
import org.kde.plasma.workspace.dbus as DBus

// Avisa cuándo se usan las teclas de brillo de la pantalla. Plasma las atiende;
// esto solo escucha. Así no confunde con ellas la atenuación por inactividad.
Item {
    id: root

    signal pressed

    function handle(action: string): void {
        if (/^(Increase|Decrease) Screen Brightness( Small)?$/.test(action))
            pressed();
    }

    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: "org.kde.kglobalaccel"
        path: "/component/org_kde_powerdevil"
        iface: "org.kde.kglobalaccel.Component"
        // Plasma antepone "dbus" al nombre de cada señal.
        function dbusglobalShortcutPressed(component, action, time) { root.handle(String(action)); }
        function dbusglobalShortcutRepeated(component, action, time) { root.handle(String(action)); }
    }
}

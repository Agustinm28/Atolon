pragma Singleton
import QtQuick
import Quickshell
import org.kde.notificationmanager as Notifications
import org.kde.plasma.private.brightnesscontrolplugin as Brightness
import org.kde.plasma.workspace.dbus as DBus

// Brillo, luz nocturna y no molestar a través de los servicios de Plasma.
Singleton {
    id: root

    // Filas con displayName, label, brightness y maxBrightness.
    readonly property var displays: brightness.displays

    // El modo "Constant" es el que activa Atolon; si el usuario tiene un horario
    // configurado en Plasma, el botón solo lo suspende y lo reanuda.
    readonly property bool nightEnabled: Boolean(night.properties.enabled)
    readonly property bool nightInhibited: Boolean(night.properties.inhibited)
    readonly property bool nightConstant: Number(night.properties.mode) === 0
    readonly property bool nightActive: nightEnabled && !nightInhibited

    property bool dnd: false

    function setBrightness(display: string, value: int): void {
        brightness.setBrightness(display, value);
    }
    function toggleNight(): void {
        if (nightEnabled && (nightInhibited || !nightConstant)) {
            Quickshell.execDetached(["qdbus6", "org.kde.kglobalaccel", "/component/kwin",
                "org.kde.kglobalaccel.Component.invokeShortcut", "Toggle Night Color"]);
            return;
        }
        const on = !nightEnabled;
        const write = (key, value) => `kwriteconfig6 --notify --file kwinrc --group NightColor --key ${key} ${value}`;
        Quickshell.execDetached(["sh", "-c", (on ? write("Mode", "Constant") + " && " : "") + write("Active", on)]);
    }
    function refreshDnd(): void {
        const until = notifications.notificationsInhibitedUntil;
        dnd = Boolean(until) && !isNaN(until.getTime()) && until.getTime() > Date.now();
    }
    function setDnd(on: bool): void {
        if (on) {
            const until = new Date();
            until.setFullYear(until.getFullYear() + 1);
            notifications.notificationsInhibitedUntil = until;
        } else {
            notifications.notificationsInhibitedUntil = undefined;
        }
        notifications.save();
        refreshDnd();
    }

    Brightness.ScreenBrightnessControl {
        id: brightness
        isSilent: true
    }
    DBus.Properties {
        id: night
        busType: DBus.BusType.Session
        service: "org.kde.KWin"
        path: "/org/kde/KWin/NightLight"
        iface: "org.kde.KWin.NightLight"
    }
    Notifications.Settings {
        id: notifications
        live: true
        onNotificationsInhibitedUntilChanged: root.refreshDnd()
    }
    Component.onCompleted: refreshDnd()
}

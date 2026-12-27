import QtQuick
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.platform.kde

Column {
    id: root

    readonly property var batteries: UPower.devices.values.filter(d => d.ready && d.type !== UPowerDeviceType.LinePower && d.percentage > 0)
    readonly property bool laptop: UPower.devices.values.some(d => d.isLaptopBattery)

    width: parent ? parent.width : 0
    spacing: 20
    Component.onCompleted: Power.load()

    function duration(seconds: int): string {
        return seconds < 60 ? seconds + " s" : seconds < 3600 ? seconds / 60 + " min" : seconds / 3600 + (seconds === 3600 ? " hora" : " horas");
    }
    // Tiempos ofrecidos, más el actual si es otro. 0 significa nunca.
    function times(current: int, list: var, never: bool): var {
        const all = list.includes(current) || current <= 0 ? list : list.concat([current]).sort((a, b) => a - b);
        return all.map(s => ({ value: s, text: duration(s) })).concat(never ? [{ value: 0, text: "Nunca" }] : []);
    }

    Group {
        title: "Modo de energía"
        Option {
            title: "Rendimiento del procesador"
            note: PowerProfiles.degradationReason !== PerformanceDegradationReason.None ? "El equipo limitó el rendimiento" : ""
            Choice {
                options: [{ value: PowerProfile.PowerSaver, text: "Ahorro" }, { value: PowerProfile.Balanced, text: "Equilibrado" }]
                    .concat(PowerProfiles.hasPerformanceProfile ? [{ value: PowerProfile.Performance, text: "Rendimiento" }] : [])
                current: PowerProfiles.profile
                onPicked: v => PowerProfiles.profile = v
            }
        }
    }

    Choice {
        visible: root.laptop
        options: [{ value: "AC", text: "Enchufado" }, { value: "Battery", text: "Con batería" }]
        current: Power.profile
        onPicked: v => Power.profile = v
    }

    Group {
        title: "Pantalla sin uso"
        visible: Power.ready
        SelectOption {
            readonly property int time: Power.on("dim") ? Power.number("dimAfter") : 0
            title: "Atenuar después de"
            options: root.times(time, [60, 120, 300, 600, 900, 1800], true)
            current: time
            onPicked: v => Power.set(v > 0 ? { dim: true, dimAfter: v } : { dim: false })
        }
        SelectOption {
            readonly property int time: Power.on("screenOff") ? Power.number("screenOffAfter") : 0
            title: "Apagar después de"
            options: root.times(time, [60, 120, 300, 600, 900, 1800, 3600], true)
            current: time
            onPicked: v => Power.set(v > 0 ? { screenOff: true, screenOffAfter: v } : { screenOff: false })
        }
        SelectOption {
            visible: Power.on("screenOff")
            title: "Con la sesión bloqueada"
            options: root.times(Power.number("lockedOffAfter"), [10, 30, 60, 120, 300], false)
            current: Power.number("lockedOffAfter")
            onPicked: v => Power.set({ lockedOffAfter: v })
        }
    }

    Group {
        title: "Suspensión y apagado"
        visible: Power.ready
        SelectOption {
            readonly property int time: Power.number("sleep") !== 0 ? Power.number("sleepAfter") : 0
            visible: Power.canSuspend
            title: "Suspender sin uso después de"
            note: Power.number("sleep") === 2 ? "Ahora hiberna en lugar de suspender" : Power.number("sleep") === 8 ? "Ahora apaga en lugar de suspender" : ""
            options: root.times(time, [300, 600, 900, 1800, 3600, 7200, 10800], true)
            current: time
            // Conserva la acción elegida en Plasma, si no es suspender.
            onPicked: v => Power.set(v > 0 ? { sleep: Power.number("sleep") || 1, sleepAfter: v } : { sleep: 0 })
        }
        SelectOption {
            title: "Botón de encendido"
            options: root.actions
            current: Power.number("button")
            onPicked: v => Power.set({ button: v })
        }
        SelectOption {
            visible: root.laptop
            title: "Al cerrar la tapa"
            options: root.actions.filter(a => a.value !== 16)
            current: Power.number("lid")
            onPicked: v => Power.set({ lid: v })
        }
    }
    readonly property var actions: [
        { value: 16, text: "Preguntar qué hacer" }, { value: 1, text: "Suspender" }, { value: 2, text: "Hibernar" }, { value: 8, text: "Apagar" },
        { value: 32, text: "Bloquear" }, { value: 64, text: "Apagar la pantalla" }, { value: 0, text: "Nada" }
    ].filter(a => (a.value !== 1 || Power.canSuspend) && (a.value !== 2 || Power.canHibernate))

    Group {
        title: "Bloqueo de la sesión"
        visible: Power.ready
        SelectOption {
            readonly property int time: Power.on("lock") ? Power.number("lockAfter") * 60 : 0
            title: "Bloquear sin uso después de"
            options: root.times(time, [60, 120, 300, 600, 900, 1800, 3600], true)
            current: time
            onPicked: v => Power.set(v > 0 ? { lock: true, lockAfter: Math.round(v / 60) } : { lock: false })
        }
        SwitchOption {
            title: "Pedir la contraseña al volver de la suspensión"
            checked: Power.on("lockResume")
            onToggled: v => Power.set({ lockResume: v })
        }
    }

    Group {
        title: "Baterías"
        visible: root.batteries.length > 0
        Repeater {
            model: root.batteries
            Option {
                required property var modelData
                title: modelData.model || (modelData.isLaptopBattery ? "Batería" : "Dispositivo")
                note: modelData.state === UPowerDeviceState.Charging ? "Cargando" : modelData.healthSupported ? "Salud: " + Math.round(modelData.healthPercentage) + " %" : ""
                Label { text: Math.round(modelData.percentage * 100) + " %"; font.pixelSize: Theme.fontSize + 1; color: modelData.percentage < 0.2 ? Theme.attention : Theme.text }
            }
        }
    }

    ActionButton { text: "Más opciones de energía"; onClicked: Desktop.openSettings("kcm_powerdevilprofilesconfig") }
}

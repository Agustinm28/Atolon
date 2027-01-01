import QtQuick
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.platform.kde
import qs.services

Column {
    id: root

    readonly property bool laptop: UPower.devices.values.some(d => d.isLaptopBattery)

    width: parent ? parent.width : 0
    spacing: 20
    Component.onCompleted: Power.load()

    function duration(seconds: int): string {
        return seconds < 60 ? seconds + " s" : seconds < 3600 ? seconds / 60 + " min" : seconds / 3600 + (seconds === 3600 ? I18n.tr(" hora") : I18n.tr(" horas"));
    }
    // Tiempos ofrecidos, más el actual si es otro. 0 significa nunca.
    function times(current: int, list: var, never: bool): var {
        const all = list.includes(current) || current <= 0 ? list : list.concat([current]).sort((a, b) => a - b);
        return all.map(s => ({ value: s, text: duration(s) })).concat(never ? [{ value: 0, text: I18n.tr("Nunca") }] : []);
    }

    Group {
        visible: Power.hasProfiles
        title: I18n.tr("Modo de energía")
        Option {
            title: I18n.tr("Rendimiento del procesador")
            note: PowerProfiles.degradationReason !== PerformanceDegradationReason.None ? I18n.tr("El equipo limitó el rendimiento") : ""
            Choice {
                options: [{ value: PowerProfile.PowerSaver, text: I18n.tr("Ahorro") }, { value: PowerProfile.Balanced, text: I18n.tr("Equilibrado") }]
                    .concat(PowerProfiles.hasPerformanceProfile ? [{ value: PowerProfile.Performance, text: I18n.tr("Rendimiento") }] : [])
                current: PowerProfiles.profile
                onPicked: v => PowerProfiles.profile = v
            }
        }
    }

    Choice {
        visible: root.laptop
        options: [{ value: "AC", text: I18n.tr("Enchufado") }, { value: "Battery", text: I18n.tr("Con batería") }]
        current: Power.profile
        onPicked: v => Power.profile = v
    }

    Group {
        title: I18n.tr("Pantalla sin uso")
        visible: Power.ready
        SelectOption {
            readonly property int time: Power.on("dim") ? Power.number("dimAfter") : 0
            title: I18n.tr("Atenuar después de")
            options: root.times(time, [60, 120, 300, 600, 900, 1800], true)
            current: time
            onPicked: v => Power.set(v > 0 ? { dim: true, dimAfter: v } : { dim: false })
        }
        SelectOption {
            readonly property int time: Power.on("screenOff") ? Power.number("screenOffAfter") : 0
            title: I18n.tr("Apagar después de")
            options: root.times(time, [60, 120, 300, 600, 900, 1800, 3600], true)
            current: time
            onPicked: v => Power.set(v > 0 ? { screenOff: true, screenOffAfter: v } : { screenOff: false })
        }
        SelectOption {
            visible: Power.on("screenOff")
            title: I18n.tr("Con la sesión bloqueada")
            options: root.times(Power.number("lockedOffAfter"), [10, 30, 60, 120, 300], false)
            current: Power.number("lockedOffAfter")
            onPicked: v => Power.set({ lockedOffAfter: v })
        }
    }

    Group {
        title: I18n.tr("Suspensión y apagado")
        visible: Power.ready
        SelectOption {
            readonly property int time: Power.number("sleep") !== 0 ? Power.number("sleepAfter") : 0
            visible: Power.canSuspend
            title: I18n.tr("Suspender sin uso después de")
            note: Power.number("sleep") === 2 ? I18n.tr("Ahora hiberna en lugar de suspender") : Power.number("sleep") === 8 ? I18n.tr("Ahora apaga en lugar de suspender") : ""
            options: root.times(time, [300, 600, 900, 1800, 3600, 7200, 10800], true)
            current: time
            // Conserva la acción elegida en Plasma, si no es suspender.
            onPicked: v => Power.set(v > 0 ? { sleep: Power.number("sleep") || 1, sleepAfter: v } : { sleep: 0 })
        }
        SelectOption {
            title: I18n.tr("Botón de encendido")
            options: root.actions
            current: Power.number("button")
            onPicked: v => Power.set({ button: v })
        }
        SelectOption {
            visible: root.laptop
            title: I18n.tr("Al cerrar la tapa")
            options: root.actions.filter(a => a.value !== 16)
            current: Power.number("lid")
            onPicked: v => Power.set({ lid: v })
        }
    }
    readonly property var actions: [
        { value: 16, text: I18n.tr("Preguntar qué hacer") }, { value: 1, text: I18n.tr("Suspender") }, { value: 2, text: I18n.tr("Hibernar") }, { value: 8, text: I18n.tr("Apagar") },
        { value: 32, text: I18n.tr("Bloquear") }, { value: 64, text: I18n.tr("Apagar la pantalla") }, { value: 0, text: I18n.tr("Nada") }
    ].filter(a => (a.value !== 1 || Power.canSuspend) && (a.value !== 2 || Power.canHibernate))

    Group {
        title: I18n.tr("Bloqueo de la sesión")
        visible: Power.ready
        SelectOption {
            readonly property int time: Power.on("lock") ? Power.number("lockAfter") * 60 : 0
            title: I18n.tr("Bloquear sin uso después de")
            options: root.times(time, [60, 120, 300, 600, 900, 1800, 3600], true)
            current: time
            onPicked: v => Power.set(v > 0 ? { lock: true, lockAfter: Math.round(v / 60) } : { lock: false })
        }
        SwitchOption {
            title: I18n.tr("Pedir la contraseña al volver de la suspensión")
            checked: Power.on("lockResume")
            onToggled: v => Power.set({ lockResume: v })
        }
    }

    Group {
        title: I18n.tr("Baterías")
        visible: Batteries.list.length > 0
        Repeater {
            model: Batteries.groups
            Option {
                id: battery
                required property var modelData
                readonly property var device: modelData.device
                readonly property bool several: modelData.split
                title: modelData.name
                note: several ? "" : device.state === UPowerDeviceState.Charging ? I18n.tr("Cargando") : device.healthSupported ? I18n.tr("Salud: ") + Math.round(device.healthPercentage) + I18n.tr(" %") : ""
                Row {
                    spacing: 16
                    Repeater {
                        model: battery.modelData.parts
                        Row {
                            id: part
                            required property var modelData
                            readonly property color ink: modelData.device.percentage < 0.2 ? Theme.attention : Theme.text
                            spacing: 4
                            Symbol { visible: part.modelData.icon !== ""; anchors.verticalCenter: parent.verticalCenter; text: part.modelData.icon; font.pixelSize: 18; color: part.ink }
                            Label { visible: battery.several && part.modelData.icon === ""; anchors.verticalCenter: parent.verticalCenter; text: part.modelData.label; font.pixelSize: Theme.fontSize + 1; color: Theme.textMuted }
                            Label { anchors.verticalCenter: parent.verticalCenter; text: Batteries.percent(part.modelData.device) + I18n.tr(" %"); font.pixelSize: Theme.fontSize + 1; color: part.ink }
                            Symbol { visible: battery.several && Batteries.charging(part.modelData.device); anchors.verticalCenter: parent.verticalCenter; text: "bolt"; font.pixelSize: 16; color: Theme.accent }
                        }
                    }
                }
            }
        }
    }

    ActionButton { text: I18n.tr("Más opciones de energía"); onClicked: Desktop.openSettings("kcm_powerdevilprofilesconfig") }
}

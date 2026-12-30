import qs.config
import qs.platform.kde

// A qué pantalla se aplica lo que se elige de los fondos animados.
Choice {
    readonly property var screens: Live.info?.screens ?? []

    visible: screens.length > 1
    options: [{ value: -1, text: I18n.tr("Todas") }].concat(screens.map((s, i) => ({ value: i, text: s.name || I18n.tr("Pantalla") + " " + (i + 1) })))
    current: Live.screen
    onPicked: v => Live.pick(v)
}

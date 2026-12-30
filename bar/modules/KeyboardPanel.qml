import QtQuick
import qs.components
import qs.config
import qs.platform.kde

// Idiomas del teclado, para elegir uno.
MenuList {
    id: root

    signal done

    width: 280
    entries: KeyboardLayouts.list.map((l, i) => ({ text: l.name, checked: i === KeyboardLayouts.current, run: () => KeyboardLayouts.pick(i) }))
        .concat([{ separator: true }, { text: I18n.tr("Agregar o quitar idiomas"), icon: "settings", run: () => Desktop.openSettings("kcm_keyboard") }])
    onPicked: entry => {
        root.done();
        entry.run();
    }
}

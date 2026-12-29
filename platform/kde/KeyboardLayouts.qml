pragma Singleton
import QtQuick
import org.kde.plasma.workspace.keyboardlayout as Plasma

// Idiomas del teclado, los que se eligen en la configuración de Plasma.
QtObject {
    id: root

    readonly property int current: source.layout
    readonly property var list: Array.from(source.layoutsList).map((l, i, all) => {
        const code = l => l.displayName || l.shortName.toUpperCase();
        // Dos variantes del mismo idioma llevan el mismo código: se numeran.
        const same = all.filter(other => code(other) === code(l));
        return { code: code(l) + (same.length > 1 ? same.indexOf(l) + 1 : ""), name: l.longName || code(l) };
    })

    function pick(index: int): void { source.layout = index; }
    function next(): void { source.switchToNextLayout(); }
    function previous(): void { source.switchToPreviousLayout(); }

    readonly property var _source: Plasma.KeyboardLayout { id: source }
}

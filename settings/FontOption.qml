import QtQuick
import qs.config

// Selector de tipografía: el menú tiene un buscador y cada nombre se ve con su
// propia letra.
Option {
    id: root

    property string current: ""
    signal picked(string value)

    DropMenu {
        text: root.current
        current: root.current
        maxWidth: root.width * 0.5
        fonts: true
        searchText: I18n.tr("Buscar una tipografía")
        emptyText: I18n.tr("No hay ninguna con ese nombre")
        // Se leen al abrir. Las de símbolos no sirven para texto.
        onOpening: {
            const all = new Set(Qt.fontFamilies());
            // Cada grosor figura también como otra familia: «Inter», «Inter Black»…
            const weight = /\s+(thin|(extra|ultra|semi|demi)? ?(light|bold)|regular|book|medium|black|heavy)$/i;
            options = Array.from(all)
                .filter(f => f === current || !/^[.@]|symbols|emoji|icons|icomoon|awesome|barcode|dingbats/i.test(f) && !all.has(f.replace(weight, "").trim() === f ? "" : f.replace(weight, "").trim()))
                .sort((a, b) => a.localeCompare(b))
                .map(f => ({ value: f, text: f }));
        }
        onPicked: value => root.picked(value)
    }
}

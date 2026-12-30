import QtQuick

// Número de los fondos animados: se guarda al dejar de moverlo, y hasta que vuelve
// leído muestra el elegido.
NumberOption {
    id: root

    property real saved: 0
    property var chosen: null
    signal picked(real value)

    value: chosen ?? saved
    onSavedChanged: if (!settle.running) chosen = null
    onChanged: v => {
        chosen = v;
        settle.restart();
    }
    Timer { id: settle; interval: 300; onTriggered: root.picked(root.chosen) }
}

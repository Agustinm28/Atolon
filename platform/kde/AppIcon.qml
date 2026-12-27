import QtQuick
import org.kde.kirigami.primitives as Kirigami

// Acepta tanto nombres de ícono como los QIcon que entrega TasksModel.
Kirigami.Icon {
    id: root

    animated: false
    // Si no, un tamaño intermedio se dibuja más chico, en la medida estándar anterior.
    roundToIconSize: false

    // No se entera de que cambió el tema de íconos: hay que pedirle que se redibuje.
    Connections {
        target: SystemLook
        function onRedrawnChanged() { redraw.restart(); }
    }
    Timer {
        id: redraw
        interval: 400
        onTriggered: {
            root.active = true;
            root.active = false;
        }
    }
}

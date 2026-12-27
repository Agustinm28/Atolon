import QtQuick
import org.kde.kirigami.primitives as Kirigami

// Acepta tanto nombres de ícono como los QIcon que entrega TasksModel.
Kirigami.Icon {
    animated: false
    // Si no, un tamaño intermedio se dibuja más chico, en la medida estándar anterior.
    roundToIconSize: false
}

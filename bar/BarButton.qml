import qs.components
import qs.config

// Botón de la barra. Se ve igual que los demás, pero responde en todo el grosor de la
// barra, hasta el borde de la pantalla, y hasta la mitad de la separación con el vecino.
Pressable {
    required property var bar
    // Cuánto responde antes y después del botón, a lo largo de la barra.
    property real before: BarMetrics.gap / 2
    property real after: BarMetrics.gap / 2

    reach: bar.reach(before, after)
}

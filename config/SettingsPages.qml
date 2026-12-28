pragma Singleton
import QtQuick
import Quickshell

// Páginas de la configuración, para su ventana y para la búsqueda del menú.
Singleton {
    readonly property var list: [
        { id: "appearance", title: I18n.tr("Apariencia"), icon: "palette", words: I18n.tr("tema color acento fuente tipografía opacidad animación idioma") },
        { id: "bar", title: I18n.tr("Barra"), icon: "dock_to_bottom", words: I18n.tr("tareas posición tamaño ocultar iconos vistas previas") },
        { id: "modules", title: I18n.tr("Módulos"), icon: "widgets", words: I18n.tr("bandeja orden") },
        { id: "menu", title: I18n.tr("Menú y paneles"), icon: "apps", words: I18n.tr("inicio portapapeles reloj calendario columnas") },
        { id: "quick", title: I18n.tr("Controles rápidos"), icon: "tune", words: I18n.tr("botones brillo multimedia") },
        { id: "notifications", title: I18n.tr("Notificaciones"), icon: "notifications", words: I18n.tr("avisos no molestar volumen") },
        { id: "windows", title: I18n.tr("Ventanas"), icon: "splitscreen_left", words: I18n.tr("acomodar diseños mitades tercios mosaico atajo separación") },
        { id: "lock", title: I18n.tr("Bloqueo e inicio"), icon: "lock", words: I18n.tr("bloquear pantalla contraseña fondo reloj inicio de sesión login sddm") },
        { id: "session", title: I18n.tr("Inicio y Plasma"), icon: "rocket_launch", words: I18n.tr("arranque panel teclas atajos") },
        { id: "updates", title: I18n.tr("Actualizaciones"), icon: "update", words: I18n.tr("versión nueva novedades actualizar") },
        { id: "look", title: I18n.tr("Aspecto del sistema"), icon: "format_paint", words: I18n.tr("ventanas iconos colores apps"), group: I18n.tr("Sistema") },
        { id: "sound", title: I18n.tr("Sonido"), icon: "volume_up", words: I18n.tr("audio volumen micrófono parlantes auriculares") },
        { id: "displays", title: I18n.tr("Pantallas"), icon: "monitor", words: I18n.tr("monitor resolución escala hercios frecuencia variable vrr freesync") },
        { id: "network", title: I18n.tr("Red"), icon: "lan", words: I18n.tr("wifi internet ethernet dns ip vpn") },
        { id: "bluetooth", title: "Bluetooth", icon: "bluetooth", words: I18n.tr("auriculares dispositivos códec") },
        { id: "power", title: I18n.tr("Energía"), icon: "bolt", words: I18n.tr("batería suspender rendimiento ahorro apagar pantalla") }
    ]
}

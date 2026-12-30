pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Preferencias del usuario. Se guardan en ~/.config/atolon/config.json y se
// recargan en vivo. ATOLON_CONFIG permite usar otro archivo (pruebas, perfiles).
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/atolon"
    readonly property var modes: ["pill", "islands", "full"]
    // Temas de versiones anteriores: "reef" pasa a ser "glass" y el resto, "atolon".
    readonly property var retired: ["windows11", "minimal", "abyss", "reef"]
    // Módulos de la barra que también pueden ir dentro del drawer de la bandeja.
    readonly property var drawerModules: ["clipboard", "battery", "keyboard"]
    readonly property var positions: ["bottom", "top", "left", "right"]

    property alias language: adapter.language
    property alias theme: adapter.theme
    property alias accent: adapter.accent
    property alias color: adapter.color
    property alias bar: adapter.bar
    property alias tasks: adapter.tasks
    property alias clock: adapter.clock
    property alias menu: adapter.menu
    property alias tray: adapter.tray
    property alias battery: adapter.battery
    property alias live: adapter.live
    property alias quick: adapter.quick
    property alias notifications: adapter.notifications
    property alias osd: adapter.osd
    property alias scroll: adapter.scroll
    property alias tiles: adapter.tiles
    property alias lock: adapter.lock
    property alias updates: adapter.updates
    property alias authorization: adapter.authorization

    // No había configuración: es la primera vez que se abre.
    property bool fresh: false
    // Ya se leyó el archivo, o se sabe que no hay.
    property bool loaded: false

    function setBarOption(key: string, value: string, allowed: var): string {
        if (!allowed.includes(value))
            return I18n.tr("Valores posibles: ") + allowed.join(", ");
        adapter.bar[key] = value;
        return "ok";
    }

    // Deja en el archivo todas las opciones, también las que nunca se cambiaron.
    function save(): void {
        file.writeAdapter();
        file.waitForJob();
    }

    // Lo que se elige en Apariencia, salvo el idioma, vuelve a lo propio de Atolon.
    // Se guarda una sola vez: releer el archivo tras un cambio desharía el siguiente.
    property bool resetting: false
    function resetAppearance(): void {
        resetting = true;
        adapter.scroll.speed = 1;
        setLook("atolon", "", "");
    }
    function setLook(theme: string, accent: string, color: string): void {
        resetting = true;
        adapter.theme = theme;
        adapter.accent = accent;
        adapter.color = color;
        resetting = false;
        file.writeAdapter();
    }

    // Un archivo no se puede vigilar mientras falte su carpeta: se crea al
    // iniciar y quienes esperan archivos ahí vuelven a cargar con `ready`.
    signal ready
    Process {
        running: true
        command: ["mkdir", "-p", root.dir + "/themes"]
        onExited: root.ready()
    }

    FileView {
        id: file
        path: Quickshell.env("ATOLON_CONFIG") || root.dir + "/config.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: if (!root.resetting) writeAdapter()
        onLoaded: Qt.callLater(() => { root.loaded = true; if (retired.includes(adapter.theme)) adapter.theme = adapter.theme === "reef" ? "glass" : "atolon"; })
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                root.fresh = true;
                writeAdapter();
            } else
                console.warn("No se pudo leer la configuración:", FileViewError.toString(error));
            root.loaded = true;
        }

        JsonAdapter {
            id: adapter

            // Uno de los de I18n.languages, o vacío: el del sistema.
            property string language: ""
            property string theme: "atolon"
            // Vacío: usa el color de acento del tema. "wallpaper": el del fondo de pantalla.
            // "plasma": el elegido en Plasma, que es el de una instalación nueva.
            property string accent: ""
            // Color de la barra, los menús y los paneles, con los mismos valores.
            property string color: ""

            property JsonObject scroll: JsonObject {
                // Píxeles por paso de la rueda y multiplicador, también para el panel táctil.
                property int step: 160
                property real speed: 1
            }

            property JsonObject bar: JsonObject {
                property string mode: "pill"
                property string position: "bottom"
                property bool autohide: true
                property int hideDelay: 450
                // Queda a la vista mientras una app pide atención.
                property bool attention: true
                // Fracción del borde que ocupa la píldora; 0 la ajusta al contenido.
                property real length: 0.7
                property int thickness: 48
                // Tamaños en píxeles; 0 los calcula a partir del grosor.
                property int itemSize: 0
                property int iconSize: 0
                property int glyphSize: 0
                property int fontSize: 0
                // Separación entre elementos.
                property int spacing: 4
                property int margin: 8
                // Nombres de monitores (p. ej. "DP-3"); vacío: todos.
                property list<string> screens: []
                property list<string> start: []
                property list<string> center: ["launcher", "search", "tasks"]
                property list<string> end: ["tray", "status", "clock"]
                // Línea al final que muestra el escritorio.
                property bool showDesktop: true
            }

            property JsonObject tasks: JsonObject {
                property list<string> launchers: ["preferred://filemanager", "preferred://browser"]
                property bool onlyCurrentDesktop: true
                property bool onlyCurrentScreen: false
                // Miniaturas de las ventanas al pasar el puntero.
                property bool previews: true
                // Mensajes sin leer y progreso de copias y descargas sobre los íconos.
                property bool badges: true
                property bool progress: true
            }

            property JsonObject menu: JsonObject {
                // Botón de inicio: "atolon", "symbol:<nombre>", ícono del sistema o ruta.
                property string icon: "atolon"
                property int width: 720
                property int height: 740
                property int columns: 7
                // Filas de apps agregadas recientemente, hasta 3; 0 oculta la sección.
                property int recentRows: 1
                // "grid" o "list"
                property string view: "grid"
                // Ids de apps o carpetas: { "name": "Juegos", "apps": ["steam"] }
                property var pinned: ["org.kde.konsole", "org.kde.dolphin", "systemsettings", "org.kde.discover"]
            }

            property JsonObject tiles: JsonObject {
                // Diseños de TileLayouts que no se muestran.
                property list<string> hidden: []
                // Píxeles entre las ventanas acomodadas y con los bordes.
                property int gap: 0
            }

            property JsonObject lock: JsonObject {
                // Imagen de fondo; vacío: la del escritorio.
                property string wallpaper: ""
                property bool blur: true
                // Formato de la hora; vacío: el de la barra.
                property string time: ""
                property bool date: true
                property bool avatar: true
                property bool media: true
                // Suspender y cambiar de usuario.
                property bool actions: true
            }

            property JsonObject authorization: JsonObject {
                // Atolon pide la contraseña de administrador en lugar de Plasma.
                property bool enabled: true
            }

            property JsonObject updates: JsonObject {
                // Busca versiones nuevas una vez por día.
                property bool auto: true
            }

            property JsonObject tray: JsonObject {
                // Íconos siempre a la vista; el resto va al drawer.
                property list<string> visible: []
                // Módulos de la barra que van dentro del drawer.
                property list<string> modules: []
            }

            property JsonObject live: JsonObject {
                // Orden de los fondos animados: name, added, size o type.
                property string sort: "name"
            }

            property JsonObject battery: JsonObject {
                // "icon": un solo ícono; "levels": cada dispositivo con su nivel.
                property string view: "icon"
            }

            property JsonObject quick: JsonObject {
                // Botones del panel, en orden.
                property list<string> tiles: ["wifi", "bluetooth", "airplane", "nightlight", "dnd", "power"]
                property bool brightness: true
                property bool media: true
            }

            property JsonObject notifications: JsonObject {
                // Atolon recibe las notificaciones en lugar de Plasma.
                property bool enabled: false
                // Segundos en pantalla cuando la app no indica otro valor.
                property int timeout: 6
                property int maxPopups: 4
                property int history: 50
                // Progreso de copias y descargas.
                property bool jobs: true
                // bottom-right, bottom-left, top-right o top-left
                property string position: "bottom-right"
                // En el panel del reloj: "top", arriba del calendario, o "side", al lado.
                property string panel: "top"
                // "separate", en dos paneles sueltos, o "joined", en uno con una línea.
                property string panelStyle: "separate"
            }

            property JsonObject osd: JsonObject {
                // Indicador al usar las teclas de volumen.
                property bool enabled: true
                // Lo mismo con las de brillo.
                property bool brightness: true
                // En todos los monitores o solo en el activo.
                property bool allScreens: true
            }

            property JsonObject clock: JsonObject {
                property string time: "HH:mm"
                property string date: "dd/MM/yyyy"
                // Primer día de la semana: 0 domingo, 1 lunes.
                property int weekStart: 1
            }
        }
    }
}

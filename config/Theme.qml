pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Tokens de diseño. Se combinan, de menor a mayor prioridad: los valores base,
// themes/<tema>.json y ~/.config/atolon/themes/<tema>.json.
Singleton {
    id: root

    // Los que trae Atolon.
    readonly property var own: ["atolon", "glass", "sand"]
    readonly property var base: ({
        background: "#e6111c26", surface: "#12d8f0ff", surfaceHover: "#20d8f0ff",
        surfacePressed: "#0cd8f0ff", border: "#1cbfe6f5", text: "#f2f7f9",
        textMuted: "#a8d5e4ec", accent: "#7fe0d4", attention: "#f2c879",
        popup: "#f5172530", radius: 20, radiusSmall: 12, borderWidth: 1,
        spacing: 4, padding: 6, fontFamily: "Inter", fontSize: 12,
        blur: true, animation: 180, indicator: "dot", tint: 0.18
    })
    readonly property var bundled: parse(bundledFile)
    readonly property var custom: parse(customFile)
    readonly property bool found: bundled !== null || custom !== null
    readonly property var tokens: Object.assign({}, base, bundled, custom)
    // Valor de Config.color y Config.accent que toma el color del fondo de pantalla.
    // Sin una imagen de la que sacarlo, queda el del tema.
    readonly property string fromPaper: "wallpaper"
    // Lo mismo con los colores elegidos en Plasma.
    readonly property string fromPlasma: "plasma"
    readonly property string chosenColor: resolve(Config.color, "color")
    readonly property string chosenAccent: resolve(Config.accent, "accent")
    // `kind`: "accent" o "color".
    function resolve(value: string, kind: string): string {
        return value === fromPaper ? paper[kind] : value === fromPlasma ? plasma[kind] : value;
    }
    // Los mismos, con el color de interfaz elegido.
    readonly property var look: recolored(tokens, chosenColor)

    function luma(c: color): real {
        return c.r * 0.299 + c.g * 0.587 + c.b * 0.114;
    }
    // Lleva los fondos, bordes y textos de un tema al tono de `value`. Mantiene las
    // transparencias y si es claro u oscuro, así que el texto siempre se lee.
    function recolored(source: var, value: string): var {
        if (!/^#[0-9a-fA-F]{6}$/.test(value))
            return source;
        const chosen = Qt.color(value);
        const dark = luma(Qt.color(source.text)) > 0.5;
        const hue = Math.max(0, chosen.hslHue);
        const panel = Qt.color(source.popup);
        // Si el color elegido sirve de fondo tal cual, se respeta su luminosidad.
        const usable = dark ? chosen.hslLightness >= 0.03 && chosen.hslLightness <= 0.26 : chosen.hslLightness >= 0.86;
        const shift = usable ? chosen.hslLightness - panel.hslLightness : 0;
        const next = Object.assign({}, source);
        for (const key of ["background", "popup"]) {
            const c = Qt.color(source[key]);
            next[key] = Qt.hsla(hue, Math.min(0.5, chosen.hslSaturation), Math.max(0.02, Math.min(0.98, c.hslLightness + shift)), c.a);
        }
        for (const key of ["surface", "surfaceHover", "surfacePressed", "border", "text", "textMuted"]) {
            const c = Qt.color(source[key]);
            next[key] = Qt.hsla(hue, chosen.hslSaturation < 0.05 ? 0 : Math.max(0, c.hslSaturation), c.hslLightness, c.a);
        }
        return next;
    }

    readonly property color background: look.background
    readonly property color surface: look.surface
    readonly property color surfaceHover: look.surfaceHover
    readonly property color surfacePressed: look.surfacePressed
    readonly property color border: look.border
    readonly property color text: look.text
    readonly property color textMuted: look.textMuted
    readonly property color accent: fitted(chosenAccent || tokens.accent, tokens.text)

    // Un acento claro no se lee sobre un tema claro: conserva el tono, más oscuro.
    function fitted(value: color, ink: color): color {
        if (luma(ink) > 0.5 || luma(value) <= 0.45)
            return value;
        const at = l => Qt.hsla(Math.max(0, value.hslHue), Math.min(0.6, value.hslSaturation), l, 1);
        let lightness = value.hslLightness;
        while (lightness > 0.2 && luma(at(lightness)) > 0.42)
            lightness -= 0.02;
        return at(lightness);
    }
    // Texto legible sobre el color de acento.
    readonly property color accentText: accent.r * 0.299 + accent.g * 0.587 + accent.b * 0.114 > 0.55 ? "#1b1b1b" : "#ffffff"
    // Fondo de lo elegido o abierto: el acento, con la intensidad del tema, o neutro.
    readonly property color selected: tokens.tint > 0 ? Qt.rgba(accent.r, accent.g, accent.b, tokens.tint) : surface
    readonly property real tint: tokens.tint
    // Marca de las ventanas abiertas: "dot" (un punto por ventana) o "line".
    readonly property string indicator: tokens.indicator
    readonly property color attention: tokens.attention
    readonly property color popup: look.popup
    readonly property int radius: tokens.radius
    readonly property int radiusSmall: tokens.radiusSmall
    readonly property int borderWidth: tokens.borderWidth
    readonly property int spacing: tokens.spacing
    readonly property int padding: tokens.padding
    readonly property string fontFamily: tokens.fontFamily
    readonly property int fontSize: tokens.fontSize
    readonly property bool blur: tokens.blur
    readonly property int animation: tokens.animation

    function parse(file: var): var {
        const text = file.text();
        if (!text)
            return null;
        try {
            return JSON.parse(text);
        } catch (e) {
            console.warn("Tema con JSON no válido:", file.path, e);
            return null;
        }
    }

    // Ajustes propios sobre el tema actual; undefined quita el ajuste.
    function setToken(key: string, value: var): void {
        const next = Object.assign({}, custom);
        if (value === undefined)
            delete next[key];
        else
            next[key] = value;
        customFile.setText(JSON.stringify(next, null, 4) + "\n");
    }
    function resetTokens(): void {
        customFile.setText("{}\n");
    }

    // Quita los ajustes de todos los temas de Atolon; los creados a mano no se tocan.
    function resetAll(): void {
        Quickshell.execDetached(["sh", "-c", 'cd "$1" || exit; shift; for t; do [ ! -e "$t.json" ] || echo "{}" > "$t.json"; done', "sh", Config.dir + "/themes"].concat(own));
    }

    // Los últimos colores del fondo; los escribe WallpaperColors. Guardados, la barra
    // abre con ellos sin esperar a leer la imagen.
    readonly property alias paper: paperColors
    function setPaper(accent: string, color: string): void {
        if (paper.accent === accent && paper.color === color)
            return;
        paperColors.accent = accent;
        paperColors.color = color;
        paperFile.writeAdapter();
    }
    FileView {
        id: paperFile
        path: Config.dir + "/wallpaper.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        JsonAdapter {
            id: paperColors
            property string accent: ""
            property string color: ""
        }
    }

    // Los colores de Plasma; los escribe colors.py.
    readonly property alias plasma: plasmaColors
    function reloadPlasma(): void {
        plasmaFile.reload();
        plasmaFile.waitForJob();
    }
    FileView {
        id: plasmaFile
        path: Config.dir + "/plasma.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        JsonAdapter {
            id: plasmaColors
            property string accent: ""
            property string color: ""
            property bool dark: true
        }
    }

    FileView {
        id: bundledFile
        path: Quickshell.shellPath("themes/" + Config.theme + ".json")
        blockAllReads: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    Connections {
        target: Config
        function onReady() {
            customFile.reload();
            paperFile.reload();
            plasmaFile.reload();
        }
    }
    FileView {
        id: customFile
        path: Config.dir + "/themes/" + Config.theme + ".json"
        blockAllReads: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
}

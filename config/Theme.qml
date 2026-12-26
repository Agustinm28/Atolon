pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Tokens de diseño. Se combinan, de menor a mayor prioridad: los valores base,
// themes/<tema>.json y ~/.config/atolon/themes/<tema>.json.
Singleton {
    id: root

    readonly property var base: ({
        background: "#d91c2020", surface: "#14ffffff", surfaceHover: "#1fffffff",
        surfacePressed: "#0fffffff", border: "#1affffff", text: "#ffffff",
        textMuted: "#b3ffffff", accent: "#d9a0e6", attention: "#f5a35c",
        popup: "#f2242828", radius: 14, radiusSmall: 7, borderWidth: 1,
        spacing: 4, padding: 6, iconSize: 26, fontFamily: "Inter", fontSize: 12,
        blur: true, animation: 180
    })
    readonly property var bundled: parse(bundledFile)
    readonly property var custom: parse(customFile)
    readonly property bool found: bundled !== null || custom !== null
    readonly property var tokens: Object.assign({}, base, bundled, custom)

    readonly property color background: tokens.background
    readonly property color surface: tokens.surface
    readonly property color surfaceHover: tokens.surfaceHover
    readonly property color surfacePressed: tokens.surfacePressed
    readonly property color border: tokens.border
    readonly property color text: tokens.text
    readonly property color textMuted: tokens.textMuted
    readonly property color accent: Config.accent || tokens.accent
    // Texto legible sobre el color de acento.
    readonly property color accentText: accent.r * 0.299 + accent.g * 0.587 + accent.b * 0.114 > 0.55 ? "#1b1b1b" : "#ffffff"
    readonly property color attention: tokens.attention
    readonly property color popup: tokens.popup
    readonly property int radius: tokens.radius
    readonly property int radiusSmall: tokens.radiusSmall
    readonly property int borderWidth: tokens.borderWidth
    readonly property int spacing: tokens.spacing
    readonly property int padding: tokens.padding
    readonly property int iconSize: tokens.iconSize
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
        function onReady() { customFile.reload(); }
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

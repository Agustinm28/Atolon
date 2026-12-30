pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Textos de la interfaz. El código está escrito en español, que sirve de clave en
// i18n/<idioma>.json. Lo que falte traducir se ve en español.
Singleton {
    id: root

    readonly property var languages: [
        { value: "es", text: "Español" },
        { value: "en", text: "English" },
        { value: "de", text: "Deutsch" },
        { value: "fr", text: "Français" },
        { value: "it", text: "Italiano" },
        { value: "pt", text: "Português (Brasil)" },
        { value: "ru", text: "Русский" }
    ]
    // Variables que define Plasma, en el orden que respetan las demás apps.
    readonly property string systemLocale: {
        const all = Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG") || "";
        const plain = /^(C|POSIX)(\.|$)/.test(all);
        return ((!plain && Quickshell.env("LANGUAGE")) || all).split(":")[0].split(/[.@]/)[0];
    }
    // Sin traducción para el idioma del sistema, se usa inglés.
    readonly property string system: known(systemLocale.split("_")[0]) ?? "en"
    readonly property string language: known(Config.language) ?? system
    // Para los nombres de días y meses; conserva la región si el idioma es el del sistema.
    readonly property var locale: Qt.locale(systemLocale.split("_")[0] === language ? systemLocale : language)

    readonly property var texts: {
        if (language === "es")
            return {};
        try {
            return JSON.parse(file.text());
        } catch (e) {
            console.warn("No se pudo leer la traducción:", file.path, e);
            return {};
        }
    }

    function known(code: string): var {
        return languages.some(l => l.value === code) ? code : undefined;
    }
    function tr(text: string): string {
        return texts[text] ?? text;
    }
    // Sin tildes ni mayúsculas, para buscar.
    function plain(text: string): string {
        return (text || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim();
    }
    // Errores de los scripts: "motivo" o "motivo: detalle".
    function error(text: string): string {
        const at = text.indexOf(": ");
        return texts[text] ?? (at > 0 ? tr(text.slice(0, at)) + text.slice(at) : text);
    }

    FileView {
        id: file
        path: Quickshell.shellPath("i18n/" + (root.language === "es" ? "en" : root.language) + ".json")
        blockAllReads: true
        // Una actualización puede cambiar los textos con Atolon abierto.
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
}

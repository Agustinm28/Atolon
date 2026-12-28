import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.config

// Combinación de teclas: se elige apretándola. Si ya la usa otra cosa, pregunta
// antes de tomarla.
Option {
    id: root

    // Combinación actual; vacía: sin atajo.
    property string keys: ""
    property string help: ""
    property bool busy: false
    signal picked(int key, string keys)
    signal cleared

    property bool capturing: false
    property string problem: ""
    // { key, keys, owner } a la espera de una confirmación.
    property var pending: null

    readonly property var names: ({
        [Qt.Key_Space]: "Space", [Qt.Key_Escape]: "Esc", [Qt.Key_Tab]: "Tab", [Qt.Key_Backspace]: "Backspace", [Qt.Key_Return]: "Return", [Qt.Key_Enter]: "Enter",
        [Qt.Key_Insert]: "Ins", [Qt.Key_Delete]: "Del", [Qt.Key_Pause]: "Pause", [Qt.Key_Print]: "Print", [Qt.Key_Home]: "Home", [Qt.Key_End]: "End",
        [Qt.Key_Left]: "Left", [Qt.Key_Up]: "Up", [Qt.Key_Right]: "Right", [Qt.Key_Down]: "Down", [Qt.Key_PageUp]: "PgUp", [Qt.Key_PageDown]: "PgDown"
    })

    note: busy ? I18n.tr("Aplicando los cambios…")
        : pending ? pending.keys + I18n.tr(" ya se usa para: ") + pending.owner
        : problem || (capturing ? I18n.tr("Tiene que incluir Meta, o Ctrl y Alt. Esc cancela") : help)

    function start(): void {
        problem = "";
        pending = null;
        capturing = true;
        catcher.forceActiveFocus();
    }
    // Sigue esperando hasta que la combinación sirva.
    function capture(event: var): void {
        if ([Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Control, Qt.Key_Alt, Qt.Key_AltGr, Qt.Key_Shift, Qt.Key_CapsLock, Qt.Key_NumLock].includes(event.key))
            return;
        let mods = event.modifiers & (Qt.MetaModifier | Qt.ControlModifier | Qt.AltModifier | Qt.ShiftModifier);
        const key = event.key === Qt.Key_Backtab ? Qt.Key_Tab : event.key;
        if (key === Qt.Key_Escape && mods === 0) {
            capturing = false;
            return;
        }
        const letter = key > 0x20 && key < 0x100 ? String.fromCharCode(key) : "";
        const name = names[key] ?? (key >= Qt.Key_F1 && key <= Qt.Key_F35 ? "F" + (key - Qt.Key_F1 + 1) : letter);
        // Con los símbolos y los números, Shift ya cambió la tecla.
        if (letter && letter.toLowerCase() === letter.toUpperCase())
            mods &= ~Qt.ShiftModifier;
        const enough = (mods & Qt.MetaModifier) || ((mods & Qt.ControlModifier) && (mods & Qt.AltModifier));
        if (!name || !enough || (event.modifiers & Qt.KeypadModifier))
            return;
        capturing = false;
        const text = [[Qt.MetaModifier, "Meta"], [Qt.ControlModifier, "Ctrl"], [Qt.AltModifier, "Alt"], [Qt.ShiftModifier, "Shift"]]
            .filter(m => mods & m[0]).map(m => m[1]).concat([name]).join("+");
        if (text === keys)
            return;
        lookup.found = { key: key | mods, keys: text };
        lookup.running = true;
    }

    Process {
        id: lookup
        property var found: null
        command: ["python3", Quickshell.shellPath("platform/kde/session.py"), "owner", String(found?.key ?? 0)]
        stdout: StdioCollector {
            onStreamFinished: {
                const owner = text.trim();
                if (owner === "atolon")
                    root.problem = lookup.found.keys + I18n.tr(" ya abre otra parte de Atolon");
                else if (owner)
                    root.pending = Object.assign({ owner }, lookup.found);
                else
                    root.picked(lookup.found.key, lookup.found.keys);
            }
        }
    }

    // Pausa los atajos del sistema para poder apretarlos.
    ShortcutInhibitor { window: root.QsWindow.window; enabled: root.capturing }

    Row {
        spacing: 8

        ActionButton {
            visible: root.pending !== null
            text: I18n.tr("Cancelar")
            onClicked: root.pending = null
        }
        ActionButton {
            visible: root.pending !== null
            text: I18n.tr("Usar igual")
            onClicked: {
                const p = root.pending;
                root.pending = null;
                root.picked(p.key, p.keys);
            }
        }
        ActionButton {
            id: catcher
            visible: root.pending === null
            enabled: !root.busy && !lookup.running
            text: root.capturing ? I18n.tr("Apretá las teclas…") : root.keys || I18n.tr("Elegir atajo")
            border.width: root.capturing ? 1 : 0
            border.color: Theme.accent
            onClicked: root.capturing ? root.capturing = false : root.start()
            onActiveFocusChanged: if (!activeFocus) root.capturing = false
            Keys.onPressed: event => {
                if (!root.capturing)
                    return;
                event.accepted = true;
                root.capture(event);
            }
        }
        Pressable {
            visible: root.keys !== "" && !root.capturing && root.pending === null
            enabled: !root.busy
            width: 34
            height: 34
            onClicked: { root.problem = ""; root.cleared(); }
            Symbol { anchors.centerIn: parent; text: "close"; color: Theme.textMuted }
        }
    }
}

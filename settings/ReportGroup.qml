import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// Abre el formulario de problemas de GitHub con las versiones ya escritas.
Group {
    id: root

    property var report: null

    title: I18n.tr("¿Algo no funciona?")

    Process {
        running: true
        command: ["python3", Quickshell.shellPath("services/report.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.report = JSON.parse(text);
                } catch (e) {
                    console.warn("No se pudieron reunir los datos del sistema:", e);
                }
            }
        }
    }

    Option {
        title: I18n.tr("Informar un problema")
        note: I18n.tr("Abre un formulario en GitHub con estos datos. Nada se envía hasta que lo confirmes ahí")
        ActionButton {
            text: I18n.tr("Abrir GitHub")
            enabled: root.report !== null
            onClicked: Qt.openUrlExternally(root.report.url)
        }
    }
    Label {
        visible: root.report !== null
        x: 16
        width: parent.width - 32
        bottomPadding: 14
        text: root.report?.text ?? ""
        color: Theme.textMuted
        wrapMode: Text.Wrap
        maximumLineCount: 14
        lineHeight: 1.25
    }
}

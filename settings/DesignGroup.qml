import QtQuick
import QtQuick.Dialogs
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// Guardar el diseño en un archivo para compartirlo, y usar el de otra persona.
Group {
    id: root

    property string message: ""
    property bool failed: false

    title: I18n.tr("Compartir tu diseño")

    function run(args: var, done: string): void {
        // design.py parte del archivo, que puede no tener las opciones más nuevas.
        Config.save();
        job.done = done;
        job.command = ["python3", Quickshell.shellPath("services/design.py")].concat(args);
        job.running = true;
    }
    function path(url: url): string {
        return decodeURIComponent(url.toString().replace(/^file:\/\//, ""));
    }
    function choose(save: bool): void {
        picker.saving = save;
        picker.active = false;
        picker.active = true;
        picker.item.open();
    }

    Process {
        id: job
        property string done: ""
        stderr: StdioCollector { id: problem }
        onExited: code => {
            root.failed = code !== 0;
            root.message = root.failed ? I18n.error(problem.text.trim()) : done;
            previous.reload();
        }
    }
    // Existe solo si hay un diseño al cual volver.
    FileView {
        id: previous
        path: Config.dir + "/design.previous.json"
        blockLoading: true
        printErrors: false
    }

    // El selector se crea al usarlo: carga el diálogo de archivos del sistema.
    Loader {
        id: picker
        property bool saving: false
        active: false
        sourceComponent: FileDialog {
            title: picker.saving ? I18n.tr("Guardar el diseño") : I18n.tr("Elegir un diseño de Atolon")
            fileMode: picker.saving ? FileDialog.SaveFile : FileDialog.OpenFile
            defaultSuffix: "json"
            nameFilters: [I18n.tr("Diseños de Atolon (*.json)")]
            onAccepted: picker.saving ? root.run(["export", root.path(selectedFile)], I18n.tr("Diseño guardado"))
                : root.run(["import", root.path(selectedFile)], I18n.tr("Diseño aplicado"))
        }
    }

    Option {
        title: I18n.tr("Guardar en un archivo")
        note: I18n.tr("Tema, colores, barra, menú y paneles. No incluye tus apps, tus imágenes ni tus monitores")
        ActionButton { text: I18n.tr("Guardar…"); enabled: !job.running; onClicked: root.choose(true) }
    }
    Option {
        title: I18n.tr("Usar un diseño guardado")
        note: I18n.tr("Reemplaza al tuyo, que queda guardado para poder volver")
        Row {
            spacing: 8
            ActionButton { visible: previous.loaded; text: I18n.tr("Volver al anterior"); enabled: !job.running; onClicked: root.run(["undo"], I18n.tr("Volvió tu diseño anterior")) }
            ActionButton { text: I18n.tr("Abrir…"); enabled: !job.running; onClicked: root.choose(false) }
        }
    }
    Label {
        visible: root.message !== "" && !job.running
        x: 16
        width: parent.width - 32
        bottomPadding: 12
        text: root.message
        color: root.failed ? Theme.attention : Theme.textMuted
        wrapMode: Text.Wrap
        maximumLineCount: 4
    }
}

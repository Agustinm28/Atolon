import QtQuick
import qs.components
import qs.config
import qs.platform.kde

// Progreso de una copia o descarga.
Rectangle {
    id: root

    required property var job
    // En el panel del reloj no hay adónde ocultar una tarea en curso.
    property bool hideable: true

    readonly property string status: {
        const d = job.details;
        if (job.failed)
            return job.message || I18n.tr("No se pudo completar");
        if (job.finished)
            return I18n.tr("Listo");
        const parts = [];
        if (job.paused)
            parts.push(I18n.tr("En pausa"));
        if (d && d.totalBytes > 0)
            parts.push(size(d.processedBytes) + I18n.tr(" de ") + size(d.totalBytes));
        else if (d && d.totalFiles > 1)
            parts.push(d.processedFiles + I18n.tr(" de ") + d.totalFiles + I18n.tr(" archivos"));
        if (d && !job.paused && d.speed > 0) {
            parts.push(size(d.speed) + "/s");
            if (d.totalBytes > 0)
                parts.push(remaining((d.totalBytes - d.processedBytes) / d.speed));
        }
        return parts.join("  ·  ");
    }

    function size(bytes: real): string {
        const units = ["B", "kB", "MB", "GB", "TB"];
        let i = 0;
        while (bytes >= 1000 && i < units.length - 1) {
            bytes /= 1000;
            i++;
        }
        return (i > 1 && bytes < 100 ? bytes.toFixed(1).replace(".", I18n.locale.decimalPoint) : Math.round(bytes)) + " " + units[i];
    }
    function remaining(seconds: real): string {
        return seconds < 60 ? Math.max(1, Math.round(seconds)) + " s" : seconds < 3600 ? Math.round(seconds / 60) + " min"
            : Math.floor(seconds / 3600) + " h " + Math.round(seconds % 3600 / 60) + " min";
    }
    function fileName(path: string): string {
        const name = path.replace(/\/+$/, "").split("/").pop();
        return name || path;
    }

    implicitHeight: content.height + 22
    radius: Theme.radius
    color: Theme.popup
    border.width: Theme.borderWidth
    border.color: job.failed ? Theme.attention : Theme.border

    MouseArea { anchors.fill: parent }

    component Tool: Pressable {
        property string icon: ""
        width: 24
        height: 24
        Symbol { anchors.centerIn: parent; text: parent.icon; font.pixelSize: 16 }
    }

    Column {
        id: content
        x: 12
        y: 10
        width: parent.width - 24
        spacing: 6

        Item {
            width: parent.width
            height: 24

            AppIcon {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                source: root.job.icon
                fallback: "folder-download"
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                x: 24
                width: buttons.x - x - 6
                text: root.job.title || root.job.app
                font.weight: Font.DemiBold
            }
            Row {
                id: buttons
                x: parent.width - width + 4
                spacing: 2

                Tool {
                    visible: root.job.finished && !root.job.failed && root.job.destination.toString() !== ""
                    icon: "folder_open"
                    onClicked: Qt.openUrlExternally(root.job.destination)
                }
                Tool {
                    visible: root.job.pausable && !root.job.finished
                    icon: root.job.paused ? "play_arrow" : "pause"
                    onClicked: root.job.paused ? root.job.resume() : root.job.pause()
                }
                Tool {
                    visible: root.job.cancelable && !root.job.finished
                    icon: "stop"
                    onClicked: root.job.cancel()
                }
                Tool {
                    visible: root.hideable || root.job.finished
                    icon: root.job.finished ? "close" : "expand_more"
                    onClicked: {
                        if (root.job.finished)
                            root.job.close();
                        else
                            root.job.hidden = true;
                    }
                }
            }
        }
        Label {
            width: parent.width
            visible: text !== ""
            text: root.fileName(root.job.details?.descriptionValue1 ?? "")
            elide: Text.ElideMiddle
        }
        Rectangle {
            visible: !root.job.finished
            width: parent.width
            height: 4
            radius: 2
            color: Theme.surfaceHover
            Rectangle {
                width: parent.width * Math.max(0, Math.min(100, root.job.percentage)) / 100
                height: parent.height
                radius: 2
                color: root.job.paused ? Theme.textMuted : Theme.accent
            }
        }
        Label {
            width: parent.width
            text: root.status
            color: Theme.textMuted
            wrapMode: Text.Wrap
            maximumLineCount: 3
        }
    }
}

import QtQuick
import org.kde.pipewire as PipeWire
import org.kde.taskmanager as TM

// Imagen en vivo de una ventana. KWin solo la transmite mientras esto existe.
Item {
    id: root

    property string uuid: ""
    readonly property bool ready: stream.ready

    TM.ScreencastingRequest {
        id: request
        uuid: root.uuid
    }
    // Oculto no recibe imágenes: hasta la primera, queda transparente.
    PipeWire.PipeWireSourceItem {
        id: stream
        readonly property bool sized: streamSize.width > 0 && streamSize.height > 0
        anchors.centerIn: parent
        width: sized ? streamSize.width : parent.width
        height: sized ? streamSize.height : parent.height
        scale: Math.min(1, parent.width / width, parent.height / height)
        // Se dibuja a tamaño real y se reduce con mipmaps, para que no se vea dentada.
        layer.enabled: true
        layer.mipmap: true
        layer.smooth: true
        nodeId: request.nodeId
    }
}

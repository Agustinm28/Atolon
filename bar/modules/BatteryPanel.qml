import QtQuick
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Nombre y nivel de cada batería.
Column {
    id: root

    signal done

    width: 300

    Label {
        visible: Batteries.list.length === 0
        width: parent.width
        height: 56
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: I18n.tr("Ningún dispositivo informa su batería")
        color: Theme.textMuted
    }
    Repeater {
        model: Batteries.groups
        Loader {
            id: entry
            required property var modelData
            width: root.width
            sourceComponent: modelData.parts.length > 1 ? several : single

            Component { id: several; BatteryParts { group: entry.modelData } }
            Component { id: single; BatteryRow { group: entry.modelData } }
        }
    }
    Pressable {
        width: root.width
        height: 36
        onClicked: {
            root.done();
            Desktop.openAtolonSettings("power");
        }
        Label { x: 10; anchors.verticalCenter: parent.verticalCenter; text: I18n.tr("Más opciones de energía"); color: Theme.textMuted }
    }
}

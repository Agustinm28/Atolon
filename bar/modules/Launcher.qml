import QtQuick
import qs.components
import qs.config
import qs.platform.kde
import qs.services

Pressable {
    id: root

    required property var bar

    implicitWidth: bar.cell
    implicitHeight: bar.cell
    highlighted: bar.menuOpen
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: event => {
        if (event.button === Qt.RightButton)
            popup.toggle();
        else
            ShellState.toggleMenu(bar.screen.name);
    }

    BarPopup {
        id: popup
        bar: root.bar
        target: root
        grabFocus: true

        MenuList {
            entries: [
                { text: I18n.tr("Cambiar el ícono"), icon: "imagesmode", run: () => Desktop.openAtolonSettings("menu") },
                { text: I18n.tr("Configuración de Atolon"), icon: "palette", run: () => Desktop.openAtolonSettings("") },
                { text: I18n.tr("Configuración del sistema"), icon: "settings", run: () => Desktop.openSettings("") }
            ]
            onPicked: entry => {
                popup.open = false;
                entry.run();
            }
        }
    }

    LauncherIcon { anchors.centerIn: parent }
}

import QtQuick
import Quickshell.Networking
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Redes Wi-Fi al alcance; busca mientras está a la vista.
Column {
    id: root

    // La conectada lleva fondo: sin espacio se funde con la que está bajo el puntero.
    spacing: 4

    // Se abrió otra ventana para seguir.
    signal handedOff

    // Red que está pidiendo contraseña o que falló.
    property string asking: ""
    property string failed: ""

    function needsPassword(network: var): bool {
        return [WifiSecurityType.Sae, WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk].includes(network.security);
    }
    function pick(network: var): void {
        failed = "";
        if (network.connected) {
            network.disconnect();
        } else if (network.known || network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe) {
            network.connect();
        } else if (needsPassword(network)) {
            asking = asking === network.name ? "" : network.name;
        } else {
            // Las redes empresariales necesitan el formulario completo.
            Desktop.openSettings("kcm_networkmanagement");
            handedOff();
        }
    }

    // Busca redes solo mientras la lista está a la vista.
    Binding {
        target: Connectivity.wifi
        when: Connectivity.wifiOn
        property: "scannerEnabled"
        value: true
        restoreMode: Binding.RestoreNone
    }
    Component.onDestruction: if (Connectivity.wifi) Connectivity.wifi.scannerEnabled = false

    Label {
        visible: Connectivity.networks.length === 0
        width: parent.width
        height: visible ? 60 : 0
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: Theme.textMuted
        text: Connectivity.wifiOn ? I18n.tr("Buscando redes…") : I18n.tr("El Wi-Fi está apagado")
    }

    Repeater {
        model: Connectivity.networks

        Column {
            id: entry
            required property var modelData
            readonly property bool open: root.asking === modelData.name && !modelData.connected
            width: parent.width

            Connections {
                target: entry.modelData
                function onConnectionFailed(reason) {
                    root.failed = entry.modelData.name;
                    if (root.needsPassword(entry.modelData))
                        root.asking = entry.modelData.name;
                }
                function onConnectedChanged() {
                    if (entry.modelData.connected && root.asking === entry.modelData.name)
                        root.asking = "";
                }
            }

            DetailRow {
                width: parent.width
                highlighted: entry.modelData.connected
                icon: Connectivity.signalIcon(entry.modelData.signalStrength)
                title: entry.modelData.name
                note: root.failed === entry.modelData.name ? I18n.tr("No se pudo conectar")
                    : entry.modelData.stateChanging ? I18n.tr("Conectando…")
                    : entry.modelData.connected ? I18n.tr("Conectada") : entry.modelData.known ? I18n.tr("Guardada") : ""
                trailing: entry.modelData.security === WifiSecurityType.Open ? "" : "lock"
                onClicked: root.pick(entry.modelData)
            }

            Loader {
                active: entry.open
                width: parent.width
                height: active ? 44 : 0
                sourceComponent: Item {
                    Rectangle {
                        x: 42
                        y: 4
                        width: parent.width - 42 - 46
                        height: 34
                        radius: Theme.radiusSmall
                        color: Theme.surface
                        border.width: 1
                        border.color: password.activeFocus ? Theme.accent : Theme.border

                        Label {
                            x: 10
                            anchors.verticalCenter: parent.verticalCenter
                            visible: password.text === ""
                            text: I18n.tr("Contraseña")
                            color: Theme.textMuted
                        }
                        TextInput {
                            id: password
                            x: 10
                            width: parent.width - 20
                            height: parent.height
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                            clip: true
                            color: Theme.text
                            selectionColor: Theme.accent
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            HoverHandler { cursorShape: Qt.IBeamCursor }
                            Component.onCompleted: forceActiveFocus()
                            onAccepted: join.submit()
                        }
                    }
                    Pressable {
                        id: join
                        function submit(): void {
                            if (password.text.length < 8)
                                return;
                            root.failed = "";
                            entry.modelData.connectWithPsk(password.text);
                            password.text = "";
                        }
                        x: parent.width - width - 4
                        y: 4
                        width: 36
                        height: 34
                        filled: true
                        opacity: password.text.length < 8 ? 0.5 : 1
                        onClicked: submit()
                        Symbol { anchors.centerIn: parent; text: "arrow_forward" }
                    }
                }
            }
        }
    }
}

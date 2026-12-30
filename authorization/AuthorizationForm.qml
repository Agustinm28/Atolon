import QtQuick
import Quickshell.Widgets
import qs.components
import qs.config
import qs.platform.kde

// El pedido: qué se quiere hacer, quién lo autoriza y su contraseña.
Surface {
    id: root

    required property var flow
    // Se envió y el sistema todavía no respondió.
    property bool checking: false
    property bool wrong: false
    readonly property bool canSend: (flow?.isResponseRequired ?? false) && !checking
    readonly property var people: Array.from(flow?.identities ?? []).filter(i => !i.isGroup)
    // Un código de un solo uso, por ejemplo, trae su propio texto.
    readonly property string prompt: {
        const text = (flow?.inputPrompt ?? "").trim().replace(/:$/, "");
        return !text || /^(password|contraseña)$/i.test(text) ? I18n.tr("Contraseña") : text;
    }

    function send(): void {
        if (!canSend)
            return;
        const text = input.text;
        input.clear();
        wrong = false;
        checking = true;
        flow.submit(text);
    }
    function choose(identity: var): void {
        if (identity === flow.selectedIdentity)
            return;
        input.clear();
        wrong = false;
        checking = false;
        flow.selectedIdentity = identity;
    }

    // Con varios administradores, primero quien está usando la sesión.
    Component.onCompleted: {
        const me = people.find(i => i.string === Desktop.loginName);
        if (me)
            choose(me);
        input.forceActiveFocus();
    }
    Component.onDestruction: input.clear()
    Connections {
        target: root.flow
        function onAuthenticationFailed() {
            // Cambiar de persona también termina el intento anterior como fallido.
            root.wrong = root.checking;
            root.checking = false;
            input.forceActiveFocus();
        }
        // También puede pedir un segundo dato.
        function onIsResponseRequiredChanged() { if (root.flow?.isResponseRequired) root.checking = false; }
    }

    color: Theme.popup
    width: 400
    height: column.height + 48
    Keys.onEscapePressed: flow.cancelAuthenticationRequest()

    Column {
        id: column
        x: 24
        y: 24
        width: parent.width - 48
        spacing: 16

        Row {
            width: parent.width
            spacing: 14

            Rectangle {
                width: 40
                height: 40
                radius: Math.min(20, Theme.radiusSmall + 4)
                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                Symbol { anchors.centerIn: parent; text: "lock"; font.pixelSize: 22; color: Theme.accent }
            }
            Label { anchors.verticalCenter: parent.verticalCenter; text: I18n.tr("Se necesita autorización"); font.weight: Font.DemiBold; font.pixelSize: Theme.fontSize + 3 }
        }

        // Qué se pide, y el permiso del sistema al que corresponde.
        Rectangle {
            width: parent.width
            height: request.height + 24
            radius: Theme.radiusSmall
            color: Theme.surface
            border.width: Theme.borderWidth
            border.color: Theme.border

            Column {
                id: request
                x: 14
                y: 12
                width: parent.width - 28
                spacing: 6
                Label { width: parent.width; text: root.flow?.message ?? ""; wrapMode: Text.Wrap; maximumLineCount: 6; lineHeight: 1.15 }
                Label { width: parent.width; text: root.flow?.actionId ?? ""; color: Theme.textMuted; font.pixelSize: Theme.fontSize - 1; elide: Text.ElideMiddle }
            }
        }

        Column {
            width: parent.width
            spacing: 4

            Repeater {
                model: root.people
                Pressable {
                    id: row
                    required property var modelData
                    readonly property bool self: modelData.string === Desktop.loginName
                    width: parent.width
                    height: 44
                    // Con una sola persona no hay nada que elegir.
                    enabled: root.people.length > 1
                    highlighted: enabled && modelData === root.flow?.selectedIdentity
                    onClicked: {
                        root.choose(modelData);
                        input.forceActiveFocus();
                    }

                    ClippingRectangle {
                        x: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 32
                        height: 32
                        radius: 16
                        color: Theme.surface
                        Symbol { anchors.centerIn: parent; visible: face.status !== Image.Ready; text: "person" }
                        Image {
                            id: face
                            anchors.fill: parent
                            source: row.self ? Desktop.userIcon : ""
                            sourceSize: Qt.size(64, 64)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                    Label {
                        x: 48
                        width: parent.width - 58
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.self ? Desktop.userName : row.modelData.displayName || row.modelData.string
                        textFormat: Text.PlainText
                    }
                }
            }
        }

        Column {
            width: parent.width
            spacing: 8

            Rectangle {
                width: parent.width
                height: 40
                radius: Theme.radiusSmall
                color: Theme.surface
                border.width: 1
                border.color: root.wrong ? Theme.attention : input.activeFocus ? Theme.accent : Theme.border

                MouseArea {
                    width: input.x + input.width
                    height: parent.height
                    cursorShape: Qt.IBeamCursor
                    onPressed: input.forceActiveFocus()
                }
                Label { x: input.x; width: input.width; anchors.verticalCenter: parent.verticalCenter; visible: input.text === ""; text: root.checking ? I18n.tr("Comprobando…") : root.prompt; textFormat: Text.PlainText; color: Theme.textMuted }
                TextInput {
                    id: input
                    property bool reveal: false
                    x: 14
                    width: parent.width - x - 44
                    height: parent.height
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    focus: true
                    selectByMouse: true
                    readOnly: root.checking
                    echoMode: reveal || (root.flow?.responseVisible ?? false) ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "●"
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                    color: Theme.text
                    selectionColor: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize + 1
                    onTextEdited: root.wrong = false
                    onAccepted: root.send()
                    HoverHandler { cursorShape: Qt.IBeamCursor }
                }
                Pressable {
                    visible: input.text !== "" && !(root.flow?.responseVisible ?? false)
                    x: parent.width - width - 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    onClicked: {
                        input.reveal = !input.reveal;
                        input.forceActiveFocus();
                    }
                    Symbol { anchors.centerIn: parent; text: input.reveal ? "visibility_off" : "visibility"; font.pixelSize: 18; color: Theme.textMuted }
                }
            }
            Label {
                readonly property string extra: root.flow?.supplementaryMessage ?? ""
                visible: text !== ""
                width: parent.width
                text: root.wrong ? I18n.tr("Contraseña incorrecta") : extra
                textFormat: Text.PlainText
                color: root.wrong || (root.flow?.supplementaryIsError ?? false) ? Theme.attention : Theme.textMuted
                wrapMode: Text.Wrap
                maximumLineCount: 3
            }
        }

        Row {
            anchors.right: parent.right
            spacing: 8
            Pressable {
                width: Math.max(100, cancel.implicitWidth + 32)
                height: 36
                onClicked: root.flow.cancelAuthenticationRequest()
                Label { id: cancel; anchors.centerIn: parent; text: I18n.tr("Cancelar") }
            }
            Pressable {
                width: Math.max(120, accept.implicitWidth + 32)
                height: 36
                color: hovered ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
                enabled: root.canSend
                opacity: enabled ? 1 : 0.5
                onClicked: root.send()
                Label { id: accept; anchors.centerIn: parent; color: Theme.accentText; font.weight: Font.DemiBold; text: I18n.tr("Autorizar") }
            }
        }
    }
}

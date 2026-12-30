import QtQuick
import QtQuick.Effects

// Lo que se ve en el bloqueo y en el inicio de sesión: fondo, reloj y la contraseña.
// Sigue el mismo orden que Plasma con `auth`: empezar, responder y salir solo
// cuando avisa que está bien.
FocusScope {
    id: root

    required property var settings
    required property var auth
    property string userName: ""
    property string userImage: ""
    property bool capsLock: false
    // Botones del pie: { icon, text, run } o, si abren una lista, { icon, text, items }.
    // Con `ask`, { title, yes }, piden confirmación antes de `run`.
    property var actions: []
    property var menu: null
    property var asking: null
    property bool fingerprint: false
    property bool smartcard: false
    property var methods: []
    // Si se esconde la contraseña al rato de no usarla.
    property bool idles: true
    // Hay que escribir también el usuario.
    property bool askName: false
    readonly property alias typedName: nameInput.text
    // Se puede entrar sin escribir nada.
    property bool allowEmpty: false

    // Según la forma de desbloquear elegida.
    property bool passwordField: true
    property bool expectingPrompt: false
    property bool showPrompt: false

    readonly property var look: settings.look
    readonly property var options: settings.options
    readonly property var texts: settings.texts
    readonly property bool software: GraphicsInfo.api === GraphicsInfo.Software

    property bool awake: false
    // Aparece por el teclado de otro monitor: no le quita el foco.
    property bool following: false
    property string message: ""
    // Ya está autorizado sin contraseña: falta un clic, para no abrir por accidente.
    property bool free: false
    // Contraseña a la espera de que termine la demora por un intento fallido.
    property string pending: ""
    readonly property bool delayed: auth.inPasswordDelay === true || auth.pamTimeout === true
    readonly property bool busy: input.text.length > 0 || pending !== "" || free

    focus: true

    function focusField(): void {
        (asking ? question : askName && !nameInput.text ? nameInput : input).forceActiveFocus();
    }
    function clear(): void {
        pending = "";
        PasswordSync.password = "";
    }
    function wake(): void {
        awake = true;
        idle.restart();
    }
    function say(text: string): void {
        if (!text)
            return;
        if (!message.split("\n").includes(text))
            message = message ? message + "\n" + text : text;
        forget.restart();
    }
    function submit(): void {
        if (free) {
            Qt.quit();
            return;
        }
        if (askName && !nameInput.text) {
            focusField();
            return;
        }
        // Un Enter de más no cuenta como intento fallido.
        if (!input.text && !auth.prompt && !allowEmpty)
            return;
        if (delayed)
            pending = input.text;
        else
            auth.respond(input.text);
    }

    // El campo enfocado puede haber dejado de verse.
    onAskNameChanged: if (awake) focusField()
    onDelayedChanged: {
        if (!delayed && pending) {
            const password = pending;
            pending = "";
            auth.respond(password);
        }
    }
    onAwakeChanged: {
        if (awake) {
            if (!following)
                Window.window?.requestActivate();
            idle.restart();
            focusField();
            auth.startAuthenticating();
        } else {
            input.reveal = false;
            menu = null;
            asking = null;
            auth.stopAuthenticating();
        }
    }

    Connections {
        target: PasswordSync
        function onTyped() {
            root.following = !root.Window.active;
            root.wake();
            root.following = false;
        }
        function onDismissed() {
            root.menu = null;
            if (root.idles)
                root.awake = false;
        }
    }
    Connections {
        target: root.auth
        function onFailed(kind) {
            // Los otros son lectores de huella o tarjeta, que avisan aparte.
            if (kind != 0)
                return;
            root.clear();
            root.say(root.texts.failed);
            shake.restart();
            root.auth.startAuthenticating();
        }
        function onSucceeded() {
            // Detiene lo que siga en curso, para que no venza ningún plazo.
            root.auth.stopAuthenticating();
            if (!root.expectingPrompt || root.auth.hadPrompt)
                Qt.quit();
            else
                root.free = true;
        }
        function onInfoMessageChanged() { root.say(root.auth.infoMessage); }
        function onErrorMessageChanged() { root.say(root.auth.errorMessage); }
        function onPromptChanged() { root.say(root.auth.prompt); }
        function onPromptForSecretChanged() {
            input.reveal = false;
            root.focusField();
            if (root.showPrompt)
                root.say(root.auth.promptForSecret);
        }
        function onNoninteractiveError(kind, reader) { root.say(reader?.errorMessage ?? ""); }
    }

    // Mantiene activa la comprobación mientras se ve el campo.
    Timer { interval: 1000; repeat: true; running: root.awake && !root.auth.unlocked; onTriggered: root.auth.startAuthenticating() }
    Timer {
        id: idle
        interval: 10000
        onTriggered: if (root.idles) root.busy || root.menu || root.asking ? restart() : root.awake = false
    }
    // La lista de lectores tarda en saber si hay alguno conectado.
    Timer { id: readers; interval: 2000; running: root.awake }
    Timer { id: forget; interval: 6000; onTriggered: root.message = "" }

    // --- Fondo ---

    // Sin imagen queda a la vista el fondo que ponga Plasma.
    Image {
        id: photo
        anchors.fill: parent
        source: {
            const path = root.settings.wallpaper;
            const safe = path.split("/").map(encodeURIComponent).join("/");
            return !path ? "" : path.startsWith("/") ? "file://" + safe : Qt.resolvedUrl(safe);
        }
        sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    MultiEffect {
        anchors.fill: parent
        visible: opacity > 0 && photo.status === Image.Ready && root.options.blur && !root.software
        source: photo
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 64
        opacity: root.awake ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: root.look.animation * 2; easing.type: Easing.OutCubic } }
    }
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: root.awake ? 0.45 : 0.2
        Behavior on opacity { NumberAnimation { duration: root.look.animation * 2 } }
    }

    MouseArea {
        property point last: Qt.point(-1, -1)
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.awake ? Qt.ArrowCursor : Qt.BlankCursor
        onPressed: { root.menu = null; root.wake(); }
        // El primer aviso llega al aparecer la pantalla, sin que nadie mueva nada.
        onPositionChanged: mouse => {
            if (last.x >= 0 && Math.abs(mouse.x - last.x) + Math.abs(mouse.y - last.y) > 2)
                root.wake();
            last = Qt.point(mouse.x, mouse.y);
        }
    }

    // --- Reloj ---

    component Words: Text {
        color: "white"
        textFormat: Text.PlainText
        font.family: root.look.fontFamily
        font.pixelSize: 14
        elide: Text.ElideRight
    }
    component Glyph: Text {
        color: "white"
        font.family: "Material Symbols Rounded"
        font.pixelSize: 20
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    Column {
        id: clock
        property date now: new Date()
        readonly property var locale: Qt.locale(root.settings.clock.locale)

        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * (root.awake ? 0.12 : 0.2))
        spacing: 4
        Behavior on y { NumberAnimation { duration: root.look.animation * 2; easing.type: Easing.OutCubic } }

        // Justo después de cada minuto, o de cada segundo si el formato los muestra.
        Timer {
            readonly property int step: /s/.test(root.settings.clock.time) ? 1000 : 60000
            running: true
            interval: step - clock.now.getTime() % step + 20
            onTriggered: { clock.now = new Date(); restart(); }
        }

        Words {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.now.toLocaleString(clock.locale, root.settings.clock.time)
            font.pixelSize: Math.round(Math.max(56, Math.min(root.height * 0.13, 168)))
            font.weight: Font.DemiBold
        }
        Words {
            visible: root.options.date
            anchors.horizontalCenter: parent.horizontalCenter
            text: {
                const long = clock.now.toLocaleDateString(clock.locale, Locale.LongFormat);
                return long.charAt(0).toUpperCase() + long.slice(1);
            }
            font.pixelSize: 20
            opacity: 0.9
        }
    }

    // --- Contraseña ---

    component Round: Rectangle {
        id: round
        property string icon: ""
        property bool accent: false
        signal clicked
        width: 36
        height: 36
        radius: height / 2
        color: accent ? root.look.accent : area.containsMouse ? "#38ffffff" : "transparent"
        Glyph { anchors.fill: parent; text: round.icon; color: round.accent ? root.look.accentText : "white" }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: { root.wake(); round.clicked(); } }
    }

    Column {
        id: login
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: shake.offset
        y: Math.round(Math.max(clock.y + clock.height + 32, parent.height * 0.44)) + (root.awake ? 0 : 24)
        width: 340
        spacing: 14
        opacity: root.awake ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: root.look.animation * 1.5 } }
        Behavior on y { NumberAnimation { duration: root.look.animation * 2; easing.type: Easing.OutCubic } }

        SequentialAnimation {
            id: shake
            property real offset: 0
            loops: 2
            NumberAnimation { target: shake; property: "offset"; to: 10; duration: 45 }
            NumberAnimation { target: shake; property: "offset"; to: -10; duration: 90 }
            NumberAnimation { target: shake; property: "offset"; to: 0; duration: 45 }
        }

        Item {
            visible: root.options.avatar
            anchors.horizontalCenter: parent.horizontalCenter
            width: 104
            height: 104
            Rectangle {
                id: disc
                anchors.fill: parent
                radius: width / 2
                color: root.look.accent
                layer.enabled: true
                Glyph { anchors.fill: parent; visible: !root.userName; text: "person"; color: root.look.accentText; font.pixelSize: 56 }
                Words {
                    anchors.centerIn: parent
                    text: root.userName.charAt(0).toUpperCase()
                    color: root.look.accentText
                    font.pixelSize: 44
                    font.weight: Font.DemiBold
                }
            }
            Image {
                id: face
                anchors.fill: parent
                visible: false
                source: root.userImage ? "file://" + root.userImage.split("/").map(encodeURIComponent).join("/") : ""
                sourceSize: Qt.size(208, 208)
                fillMode: Image.PreserveAspectCrop
            }
            MultiEffect {
                anchors.fill: parent
                visible: face.status === Image.Ready && !root.software
                source: face
                maskEnabled: true
                maskSource: disc
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }
        }
        Words {
            visible: !root.askName
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.userName
            font.pixelSize: 20
            font.weight: Font.DemiBold
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.askName
            width: 300
            height: 46
            radius: height / 2
            color: "#40000000"
            border.width: nameInput.activeFocus ? 2 : 1
            border.color: nameInput.activeFocus ? root.look.accent : "#50ffffff"
            Words { x: 20; anchors.verticalCenter: parent.verticalCenter; visible: nameInput.text === ""; text: root.texts.user ?? ""; opacity: 0.7 }
            TextInput {
                id: nameInput
                x: 20
                width: parent.width - 40
                height: parent.height
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                color: "white"
                selectionColor: root.look.accent
                font.family: root.look.fontFamily
                font.pixelSize: 15
                KeyNavigation.tab: input
                onAccepted: if (text) input.forceActiveFocus()
                Keys.onPressed: event => { PasswordSync.typed(); event.accepted = false; }
            }
        }
        Rectangle {
            id: field
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.passwordField && !root.free
            width: 300
            height: 46
            radius: height / 2
            color: "#40000000"
            border.width: input.activeFocus ? 2 : 1
            border.color: input.activeFocus ? root.look.accent : "#50ffffff"

            Words { x: 20; anchors.verticalCenter: parent.verticalCenter; visible: input.text === ""; text: root.texts.password; opacity: 0.7 }
            TextInput {
                id: input
                property bool reveal: false
                x: 20
                width: parent.width - 100
                height: parent.height
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                text: PasswordSync.password
                // Escribir rompe el enlace: se rehace para seguir a los otros monitores.
                onTextEdited: {
                    PasswordSync.password = text;
                    text = Qt.binding(() => PasswordSync.password);
                }
                echoMode: reveal ? TextInput.Normal : TextInput.Password
                passwordCharacter: "●"
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                color: "white"
                selectionColor: root.look.accent
                cursorVisible: activeFocus && root.awake
                font.family: root.look.fontFamily
                font.pixelSize: 15
                KeyNavigation.backtab: root.askName ? nameInput : null
                Keys.onPressed: event => {
                    const seen = root.awake;
                    if (event.key === Qt.Key_Escape) {
                        // Plasma también apaga la pantalla.
                        root.clear();
                        PasswordSync.dismissed();
                        event.accepted = true;
                        return;
                    }
                    PasswordSync.typed();
                    // La barra que despierta la pantalla no es parte de la contraseña.
                    event.accepted = !seen && event.key === Qt.Key_Space;
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        event.accepted = true;
                        if (seen)
                            root.submit();
                    }
                }
            }
            Round {
                x: parent.width - 82
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text !== ""
                icon: input.reveal ? "visibility_off" : "visibility"
                onClicked: { input.reveal = !input.reveal; input.forceActiveFocus(); }
            }
            Round {
                x: parent.width - width - 5
                anchors.verticalCenter: parent.verticalCenter
                accent: true
                icon: root.pending ? "hourglass_top" : "arrow_forward"
                opacity: input.text ? 1 : 0.6
                onClicked: root.submit()
            }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.free
            width: 200
            height: 46
            radius: height / 2
            color: root.look.accent
            Words { anchors.centerIn: parent; text: root.texts.unlock; color: root.look.accentText; font.weight: Font.DemiBold }
            MouseArea { anchors.fill: parent; onClicked: root.submit() }
        }

        Words {
            width: parent.width
            visible: text !== ""
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            maximumLineCount: 4
            text: [root.capsLock ? root.texts.caps : "", root.message,
                !root.message && !readers.running && root.fingerprint ? root.texts.fingerprint : "", !root.message && !readers.running && root.smartcard ? root.texts.smartcard : ""].filter(t => t).join("\n")
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.methods.length > 1
            spacing: 8
            Repeater {
                model: root.methods
                Rectangle {
                    required property var modelData
                    width: label.implicitWidth + 28
                    height: 32
                    radius: 16
                    enabled: modelData.functional
                    opacity: enabled ? 1 : 0.4
                    color: modelData.current ? root.look.accent : "#30ffffff"
                    Words { id: label; anchors.centerIn: parent; text: parent.modelData.tooltip; font.pixelSize: 12; color: parent.modelData.current ? root.look.accentText : "white" }
                    MouseArea { anchors.fill: parent; onClicked: { root.wake(); parent.modelData.choose(); } }
                }
            }
        }
    }

    // --- Pie ---

    Loader {
        x: 32
        y: parent.height - height - 32
        active: root.options.media
        // Aparte, para que un cambio en los controles de Plasma no deje sin bloqueo.
        source: "LockMedia.qml"
        onLoaded: {
            item.look = root.look;
            item.woke.connect(root.wake);
        }
    }
    Row {
        x: parent.width - width - 32
        y: parent.height - height - 32
        spacing: 8
        opacity: root.awake ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: root.look.animation * 1.5 } }

        component Pill: Rectangle {
            id: pill
            property string icon: ""
            property string text: ""
            signal clicked
            width: caption.visible ? caption.x + caption.width + 16 : 40
            height: 40
            radius: 20
            color: hover.containsMouse ? "#48ffffff" : "#28ffffff"
            Glyph { x: 10; width: 20; height: parent.height; text: pill.icon }
            Words { id: caption; x: 36; visible: text !== ""; anchors.verticalCenter: parent.verticalCenter; text: pill.text }
            MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; onClicked: { root.wake(); pill.clicked(); root.focusField(); } }
        }

        Repeater {
            model: root.actions
            Pill {
                required property var modelData
                icon: modelData.icon
                text: modelData.text ?? ""
                onClicked: {
                    if (modelData.items) {
                        root.menu = root.menu ? null : modelData.items;
                    } else if (modelData.ask) {
                        root.menu = null;
                        question.yes = false;
                        root.asking = modelData;
                    } else {
                        modelData.run();
                    }
                }
            }
        }
    }
    // Lista de un botón del pie: usuarios o sesiones.
    Rectangle {
        visible: root.menu !== null && root.awake
        x: parent.width - width - 32
        y: parent.height - height - 84
        width: 260
        height: rows.height + 12
        radius: root.look.radius
        color: root.look.popup
        border.width: 1
        border.color: root.look.border
        Column {
            id: rows
            x: 6
            y: 6
            width: parent.width - 12
            Repeater {
                model: root.menu ?? []
                Rectangle {
                    required property var modelData
                    width: rows.width
                    height: 36
                    radius: Math.max(0, root.look.radius - 6)
                    color: over.containsMouse ? root.look.surfaceHover : "transparent"
                    Words { x: 14; width: parent.width - 50; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.text; color: root.look.text }
                    Glyph { x: parent.width - 32; width: 20; height: parent.height; visible: parent.modelData.current; text: "check"; color: root.look.accent }
                    MouseArea {
                        id: over
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            const run = parent.modelData.run;
                            root.menu = null;
                            root.wake();
                            run();
                            root.focusField();
                        }
                    }
                }
            }
        }
    }

    // --- Confirmación ---

    Rectangle {
        anchors.fill: parent
        visible: root.asking !== null
        color: "#80000000"
        MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: question.answer(false) }

        Rectangle {
            id: question
            // El botón elegido con el teclado. Empieza en Cancelar.
            property bool yes: false
            readonly property var action: root.asking

            function answer(ok: bool): void {
                const chosen = root.asking;
                if (!chosen)
                    return;
                root.asking = null;
                root.wake();
                root.focusField();
                if (ok)
                    chosen.run();
            }

            anchors.centerIn: parent
            width: 360
            height: content.height + 48
            radius: root.look.radius
            color: root.look.popup
            border.width: 1
            border.color: root.look.border
            Keys.onPressed: event => {
                event.accepted = true;
                if (event.key === Qt.Key_Escape)
                    answer(false);
                else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !event.isAutoRepeat)
                    answer(yes);
                else if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Tab, Qt.Key_Backtab].includes(event.key))
                    yes = !yes;
            }
            MouseArea { anchors.fill: parent }

            component Choice: Rectangle {
                id: choice
                property string text: ""
                property bool current: false
                signal clicked
                width: (content.width - 10) / 2
                height: 42
                radius: height / 2
                color: current ? root.look.accent : point.containsMouse ? root.look.surfaceHover : "transparent"
                border.width: current ? 0 : 1
                border.color: root.look.border
                Words { anchors.centerIn: parent; text: choice.text; color: choice.current ? root.look.accentText : root.look.text; font.weight: Font.DemiBold }
                MouseArea { id: point; anchors.fill: parent; hoverEnabled: true; onClicked: choice.clicked() }
            }
            Column {
                id: content
                x: 24
                y: 24
                width: parent.width - 48
                spacing: 16
                Glyph { width: parent.width; text: question.action?.icon ?? ""; color: root.look.accent; font.pixelSize: 34 }
                Words {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: question.action?.ask.title ?? ""
                    color: root.look.text
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                }
                Row {
                    spacing: 10
                    Choice { text: root.texts.cancel ?? ""; current: !question.yes; onClicked: question.answer(false) }
                    Choice { text: question.action?.ask.yes ?? ""; current: question.yes; onClicked: question.answer(true) }
                }
            }
        }
    }
}

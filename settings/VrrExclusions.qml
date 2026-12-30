import QtQuick
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Apps que nunca usan la frecuencia variable, para evitar que la pantalla parpadee.
Group {
    id: root

    property bool open: false
    readonly property bool always: Displays.saved.some(o => o.enabled && o.vrr === 1)
    readonly property var found: {
        const query = Apps.normalize(search.text);
        return Apps.list.filter(e => Apps.normalize(e.name).includes(query) && !VrrRules.rules.some(r => VrrRules.matches(r, e)));
    }
    function pick(entry: var): void {
        open = false;
        VrrRules.add(entry);
    }

    title: I18n.tr("Apps sin frecuencia variable")
    Component.onCompleted: VrrRules.reload()

    Label {
        x: 16
        width: parent.width - 32
        topPadding: 14
        bottomPadding: 6
        wrapMode: Text.Wrap
        maximumLineCount: 4
        color: root.always ? Theme.attention : Theme.textMuted
        text: root.always ? I18n.tr("Con «Siempre», Plasma no respeta estas exclusiones. Elegí «Automática» en Frecuencia variable para que funcionen")
            : I18n.tr("Para las que parpadean a pantalla completa. En ventana, «Automática» ya no usa la frecuencia variable")
    }
    Repeater {
        model: VrrRules.rules
        Item {
            id: row
            required property var modelData
            readonly property var entry: Apps.list.find(e => VrrRules.matches(modelData, e)) ?? null
            width: parent.width
            height: 48
            AppIcon { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; source: row.entry?.icon || "application-x-executable" }
            Column {
                x: 52
                width: drop.x - x - 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Label { width: parent.width; text: row.entry?.name ?? row.modelData.text.replace(/^Sin VRR: /, ""); font.pixelSize: Theme.fontSize + 1 }
                // Las que hiciste en Plasma, con su nombre.
                Label { width: parent.width; visible: !row.modelData.text.startsWith("Sin VRR: ") && row.entry !== null && text !== ""; text: row.modelData.text; color: Theme.textMuted }
            }
            ActionButton {
                id: drop
                x: parent.width - width - 16
                anchors.verticalCenter: parent.verticalCenter
                text: I18n.tr("Quitar")
                enabled: !VrrRules.busy
                onClicked: VrrRules.remove(row.modelData)
            }
        }
    }
    Option {
        title: I18n.tr("Agregar una app")
        note: VrrRules.picking ? I18n.tr("Hacé clic en la ventana de la app; Escape cancela") : I18n.tr("Los juegos y las apps que no figuren se eligen señalando su ventana")
        Row {
            spacing: 8
            ActionButton { text: I18n.tr("Señalar ventana"); enabled: !VrrRules.busy; onClicked: VrrRules.pick() }
            ActionButton {
                text: root.open ? I18n.tr("Cancelar") : I18n.tr("Elegir app")
                enabled: !VrrRules.busy
                onClicked: {
                    root.open = !root.open;
                    search.text = "";
                    if (root.open)
                        search.forceActiveFocus();
                }
            }
        }
    }
    Label {
        visible: VrrRules.error !== ""
        x: 16
        width: parent.width - 32
        bottomPadding: 12
        wrapMode: Text.Wrap
        color: Theme.attention
        text: I18n.tr("No se pudo completar: ") + I18n.error(VrrRules.error)
    }
    Item {
        visible: root.open
        width: parent.width
        height: 270

        Rectangle {
            x: 16
            width: parent.width - 32
            height: 34
            radius: Theme.radiusSmall
            color: Theme.surface
            border.width: 1
            border.color: search.activeFocus ? Theme.accent : Theme.border
            Symbol { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "search"; font.pixelSize: 18; color: Theme.textMuted }
            Label { x: 36; anchors.verticalCenter: parent.verticalCenter; visible: search.text === ""; text: I18n.tr("Buscar apps"); color: Theme.textMuted }
            TextInput {
                id: search
                x: 36
                width: parent.width - x - 10
                height: parent.height
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                selectByMouse: true
                color: Theme.text
                selectionColor: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                HoverHandler { cursorShape: Qt.IBeamCursor }
                onTextEdited: list.positionViewAtBeginning()
                onAccepted: if (root.found.length > 0) root.pick(root.found[0])
                Keys.onEscapePressed: root.open = false
            }
        }
        ListView {
            id: list
            x: 16
            y: 42
            width: parent.width - 32
            height: 220
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.open ? root.found : []
            Scroller { view: list }
            delegate: Pressable {
                id: app
                required property var modelData
                width: list.width - 14
                height: 38
                onClicked: root.pick(modelData)
                AppIcon { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; source: app.modelData.icon || "application-x-executable" }
                Label { x: 40; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - 12; text: app.modelData.name }
            }
        }
    }
}

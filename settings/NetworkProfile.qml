import QtQuick
import qs.components
import qs.config
import qs.services

// Conexión guardada: activarla, inicio automático, dirección IP y DNS.
ExpandRow {
    id: root

    required property var profile
    readonly property var stored: NetworkProfiles.details[profile.uuid] ?? null
    // Lo que se está editando; null: sin cambios.
    property var draft: null
    readonly property var shown: draft ?? stored
    readonly property bool manual: shown !== null && shown.method === "manual"
    readonly property bool editable: shown !== null && ["auto", "manual"].includes(shown.method)
    readonly property bool valid: shown !== null && (!manual || (NetworkProfiles.validAddress(shown.address) && (shown.gateway === "" || NetworkProfiles.validIp(shown.gateway))))
        && NetworkProfiles.dnsList(shown.dns).every(d => NetworkProfiles.validIp(d))

    function change(key: string, value: string): void {
        draft = Object.assign({}, shown, { [key]: value });
    }

    icon: NetworkProfiles.icon(profile.type)
    title: profile.name
    note: NetworkProfiles.kind(profile.type) + (profile.active ? I18n.tr(" · Conectada") : "")
    active: profile.active
    onOpenChanged: if (open) NetworkProfiles.load(profile.uuid)

    trailing: ActionButton {
        text: root.profile.active ? I18n.tr("Desconectar") : I18n.tr("Conectar")
        enabled: !NetworkProfiles.busy
        onClicked: root.profile.active ? NetworkProfiles.disconnect(root.profile.uuid) : NetworkProfiles.connect(root.profile.uuid)
    }

    SwitchOption {
        title: I18n.tr("Conectar automáticamente")
        checked: root.profile.autoconnect
        onToggled: v => NetworkProfiles.setAutoconnect(root.profile.uuid, v)
    }
    Option {
        visible: root.editable
        title: I18n.tr("Dirección IP")
        note: root.manual ? I18n.tr("Con el prefijo, por ejemplo 192.168.1.50/24") : I18n.tr("La asigna el router")
        Choice {
            options: [{ value: "auto", text: I18n.tr("Automática") }, { value: "manual", text: I18n.tr("Manual") }]
            current: root.shown?.method
            onPicked: v => root.change("method", v)
        }
    }
    TextOption {
        live: true
        visible: root.manual
        title: I18n.tr("Dirección")
        placeholder: "192.168.1.50/24"
        value: root.shown?.address ?? ""
        accepts: text => NetworkProfiles.validAddress(text)
        onEdited: v => root.change("address", v)
    }
    TextOption {
        live: true
        visible: root.manual
        title: I18n.tr("Puerta de enlace")
        placeholder: "192.168.1.1"
        value: root.shown?.gateway ?? ""
        accepts: text => text === "" || NetworkProfiles.validIp(text)
        onEdited: v => root.change("gateway", v)
    }
    TextOption {
        live: true
        visible: root.editable
        title: "DNS"
        note: I18n.tr("Separados por comas; vacío: los del router")
        placeholder: I18n.tr("Automático")
        fieldWidth: 240
        value: root.shown?.dns ?? ""
        accepts: text => NetworkProfiles.dnsList(text).every(d => NetworkProfiles.validIp(d))
        onEdited: v => root.change("dns", v)
    }
    Item {
        width: parent.width
        height: 46
        Row {
            x: parent.width - width - 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            ConfirmButton {
                label: I18n.tr("Olvidar")
                question: I18n.tr("¿Borrar la conexión?")
                enabled: !NetworkProfiles.busy
                onConfirmed: NetworkProfiles.forget(root.profile.uuid)
            }
            ActionButton {
                visible: root.draft !== null
                text: I18n.tr("Descartar")
                onClicked: root.draft = null
            }
            ActionButton {
                visible: root.draft !== null
                enabled: root.valid && !NetworkProfiles.busy
                text: root.profile.active ? I18n.tr("Guardar y reconectar") : I18n.tr("Guardar")
                onClicked: {
                    const values = root.draft;
                    const next = Object.assign({}, NetworkProfiles.details);
                    next[root.profile.uuid] = values;
                    NetworkProfiles.details = next;
                    root.draft = null;
                    NetworkProfiles.save(root.profile.uuid, values, root.profile.active);
                }
            }
        }
    }
}

import QtQuick
import qs.components
import qs.config
import qs.platform.kde

Item {
    id: root

    property int page: 0
    readonly property string pageId: pages[page].id ?? ""
    function show(id: string): void {
        const index = pages.findIndex(p => p.id === id);
        if (id && index >= 0)
            open(index);
    }
    function open(index: int): void {
        page = index;
        scroll.contentY = 0;
    }
    readonly property var pages: [
        { title: I18n.tr("Apariencia"), icon: "palette", view: appearance },
        { id: "bar", title: I18n.tr("Barra"), icon: "dock_to_bottom", view: bar },
        { title: I18n.tr("Módulos"), icon: "widgets", view: modules },
        { id: "menu", title: I18n.tr("Menú y paneles"), icon: "apps", view: menu },
        { title: I18n.tr("Controles rápidos"), icon: "tune", view: quick },
        { title: I18n.tr("Notificaciones"), icon: "notifications", view: notifications },
        { title: I18n.tr("Inicio y Plasma"), icon: "rocket_launch", view: session },
        { id: "look", title: I18n.tr("Aspecto del sistema"), icon: "format_paint", view: look, group: I18n.tr("Sistema") },
        { id: "sound", title: I18n.tr("Sonido"), icon: "volume_up", view: sound },
        { id: "displays", title: I18n.tr("Pantallas"), icon: "monitor", view: displays, footer: displaysFooter },
        { id: "network", title: I18n.tr("Red"), icon: "lan", view: network },
        { id: "bluetooth", title: "Bluetooth", icon: "bluetooth", view: bluetooth },
        { id: "power", title: I18n.tr("Energía"), icon: "bolt", view: power }
    ]

    Component { id: appearance; AppearancePage {} }
    Component { id: bar; BarPage {} }
    Component { id: modules; ModulesPage {} }
    Component { id: menu; MenuPage {} }
    Component { id: quick; QuickPage {} }
    Component { id: notifications; NotificationsPage {} }
    Component { id: session; SessionPage {} }
    Component { id: look; SystemLookPage {} }
    Component { id: sound; SoundPage {} }
    Component { id: displays; DisplaysPage {} }
    Component { id: network; NetworkPage {} }
    Component { id: bluetooth; BluetoothPage {} }
    Component { id: power; PowerPage {} }
    Component { id: displaysFooter; DisplaysFooter {} }

    Flickable {
        id: nav
        x: 12
        y: 16
        width: 216
        height: parent.height - y - 64
        contentHeight: side.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Scroller { view: nav; inset: -11 }

        Column {
            id: side
            width: 216
            spacing: 2

            Repeater {
                model: root.pages.length
                Column {
                    id: entry
                    required property int index
                    readonly property var info: root.pages[index]
                    Label {
                        visible: text !== ""
                        x: 12
                        height: 30
                        verticalAlignment: Text.AlignVCenter
                        text: entry.info.group ?? ""
                        color: Theme.textMuted
                        font.weight: Font.DemiBold
                    }
                    NavItem {
                        width: side.width
                        icon: entry.info.icon
                        text: entry.info.title
                        highlighted: root.page === entry.index
                        onClicked: root.open(entry.index)
                    }
                }
            }
        }
    }
    NavItem {
        x: 12
        y: parent.height - height - 12
        width: side.width
        icon: "settings"
        text: I18n.tr("Configuración del sistema")
        onClicked: Desktop.openSettings("")
    }

    component NavItem: Pressable {
        id: item
        property string icon: ""
        property string text: ""
        height: 40
        Symbol { x: 12; anchors.verticalCenter: parent.verticalCenter; text: item.icon; color: item.highlighted ? Theme.accent : Theme.text }
        Label { x: 46; width: parent.width - 54; anchors.verticalCenter: parent.verticalCenter; text: item.text; font.pixelSize: Theme.fontSize + 1 }
    }

    // Acciones de la página que tienen que quedar siempre a la vista.
    Loader {
        id: footer
        x: 241
        y: parent.height - height
        width: parent.width - x
        height: item ? item.implicitHeight : 0
        sourceComponent: root.pages[root.page].footer ?? null
    }

    Rectangle { x: 240; width: 1; height: parent.height; color: Theme.border }

    Flickable {
        id: scroll
        x: 241
        width: parent.width - x
        height: parent.height - footer.height
        contentHeight: body.height + 48
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Scroller { view: scroll; inset: 2 }

        Column {
            id: body
            x: Math.max(28, (scroll.width - width) / 2)
            y: 24
            width: Math.min(700, scroll.width - 56)
            spacing: 18

            Label {
                text: root.pages[root.page].title
                font.pixelSize: Theme.fontSize + 10
                font.weight: Font.DemiBold
            }
            Loader {
                width: parent.width
                sourceComponent: root.pages[root.page].view
            }
        }
    }
}

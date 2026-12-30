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
        if (id && index >= 0) {
            search.clear();
            open(index);
        }
    }
    // Al abrir una página por comando o desde el menú, su fila puede haber quedado fuera de la lista.
    function reveal(): void {
        const row = rows.itemAt(page);
        if (row)
            nav.contentY = Math.max(0, Math.min(Math.max(nav.contentY, row.y + row.height - nav.height), row.y));
    }
    function open(index: int): void {
        finder.stop();
        page = index;
        scroll.contentY = 0;
        Qt.callLater(reveal);
    }
    readonly property var views: ({ appearance, bar, modules, menu, quick, notifications, windows, lock, session, updates, look, sound, displays, network, bluetooth, power })
    readonly property var pages: SettingsPages.list.map(p => Object.assign({ view: views[p.id], footer: p.id === "displays" ? displaysFooter : null }, p))

    Component { id: appearance; AppearancePage {} }
    Component { id: bar; BarPage {} }
    Component { id: modules; ModulesPage {} }
    Component { id: menu; MenuPage {} }
    Component { id: quick; QuickPage {} }
    Component { id: notifications; NotificationsPage {} }
    Component { id: windows; WindowsPage {} }
    Component { id: lock; LockPage {} }
    Component { id: session; SessionPage {} }
    Component { id: updates; UpdatesPage {} }
    Component { id: look; SystemLookPage {} }
    Component { id: sound; SoundPage {} }
    Component { id: displays; DisplaysPage {} }
    Component { id: network; NetworkPage {} }
    Component { id: bluetooth; BluetoothPage {} }
    Component { id: power; PowerPage {} }
    Component { id: displaysFooter; DisplaysFooter {} }

    NavSearch {
        id: search
        x: 12
        y: 16
        width: 216
        height: nav.y + nav.height - y
        pages: root.pages
        onPicked: hit => {
            root.open(hit.index);
            finder.go(hit);
        }
    }
    OptionFinder { id: finder; page: body; overlay: liveMenu.item }

    Flickable {
        id: nav
        visible: !search.searching
        x: 12
        y: 64
        width: 216
        height: parent.height - y - 64
        onHeightChanged: Qt.callLater(root.reveal)
        contentHeight: side.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Scroller { view: nav; inset: -11 }

        Column {
            id: side
            width: 216
            spacing: 2

            Repeater {
                id: rows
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

    // Todas las opciones de los fondos animados, por encima de la página.
    Loader {
        id: liveMenu
        anchors.fill: parent
        z: 10
        active: Live.menu
        sourceComponent: LiveOptions {}
    }
}

import QtQuick
import qs.components
import qs.config
import qs.platform.kde

Item {
    id: root

    property int page: 0
    readonly property var pages: [
        { title: "Apariencia", icon: "palette", view: appearance },
        { title: "Barra", icon: "dock_to_bottom", view: bar },
        { title: "Módulos", icon: "widgets", view: modules },
        { title: "Menú y paneles", icon: "apps", view: menu },
        { title: "Controles rápidos", icon: "tune", view: quick },
        { title: "Notificaciones", icon: "notifications", view: notifications },
        { title: "Inicio y Plasma", icon: "rocket_launch", view: session }
    ]

    Component { id: appearance; AppearancePage {} }
    Component { id: bar; BarPage {} }
    Component { id: modules; ModulesPage {} }
    Component { id: menu; MenuPage {} }
    Component { id: quick; QuickPage {} }
    Component { id: notifications; NotificationsPage {} }
    Component { id: session; SessionPage {} }

    Column {
        id: side
        x: 12
        y: 16
        width: 216
        spacing: 2

        Repeater {
            model: root.pages.length
            NavItem {
                required property int index
                width: side.width
                icon: root.pages[index].icon
                text: root.pages[index].title
                highlighted: root.page === index
                onClicked: {
                    root.page = index;
                    scroll.contentY = 0;
                }
            }
        }
    }
    NavItem {
        x: 12
        y: parent.height - height - 16
        width: side.width
        icon: "settings"
        text: "Configuración del sistema"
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

    Rectangle { x: 240; width: 1; height: parent.height; color: Theme.border }

    Flickable {
        id: scroll
        x: 241
        width: parent.width - x
        height: parent.height
        contentHeight: body.height + 48
        clip: true
        boundsBehavior: Flickable.StopAtBounds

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

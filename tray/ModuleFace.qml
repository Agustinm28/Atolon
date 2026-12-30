import QtQuick
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Dibujo de un módulo de la barra cuando está en el drawer o se lo arrastra.
Item {
    id: root

    required property string module
    readonly property string code: module === "keyboard" ? KeyboardLayouts.list[KeyboardLayouts.current]?.code ?? "" : ""

    Symbol {
        anchors.centerIn: parent
        visible: root.code === ""
        text: ({ clipboard: "content_paste", battery: "battery_android_frame_full", keyboard: "keyboard" })[root.module] ?? ""
        color: root.module === "battery" && Batteries.anyLow ? Theme.attention : Theme.text
    }
    Label { anchors.centerIn: parent; visible: text !== ""; text: root.code; font.weight: Font.DemiBold }
}

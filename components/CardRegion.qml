import QtQuick
import Quickshell
import qs.config

// La zona que ocupa un panel de BarPopup: el principal o una tarjeta que contiene.
Region {
    required property Item base
    property Item card: null
    property bool on: true
    readonly property bool active: on && card !== null && card.visible

    x: base.x + (card && card !== base ? card.x : 0)
    y: base.y + (card && card !== base ? card.y : 0)
    width: active ? card.width : 0
    height: active ? card.height : 0
    radius: Theme.radius
}

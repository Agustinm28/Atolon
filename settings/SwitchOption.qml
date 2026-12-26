import QtQuick
import qs.components

Option {
    id: root
    property bool checked: false
    signal toggled(bool value)
    Toggle { checked: root.checked; onToggled: root.toggled(!root.checked) }
}

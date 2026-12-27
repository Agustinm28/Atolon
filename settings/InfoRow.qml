import QtQuick
import qs.components
import qs.config

Item {
    property alias title: name.text
    property alias value: data_.text
    visible: value !== ""
    width: parent ? parent.width : 0
    height: 28
    Label { id: name; x: 50; anchors.verticalCenter: parent.verticalCenter; color: Theme.textMuted }
    Label { id: data_; x: 200; width: parent.width - x - 16; anchors.verticalCenter: parent.verticalCenter }
}

import QtQuick
import qs.components
import qs.config

// Valor numérico entre dos límites; solo avisa cuando cambia el valor redondeado.
Option {
    id: root

    property real value: 0
    property real from: 0
    property real to: 100
    property real step: 1
    property string unit: ""
    // Texto para el valor mínimo, cuando significa otra cosa que cero.
    property string zero: ""
    signal changed(real value)

    Row {
        spacing: 8
        Slider {
            width: 200
            wheel: false
            value: (root.value - root.from) / (root.to - root.from)
            step: root.step / (root.to - root.from)
            onMoved: v => {
                const raw = root.from + v * (root.to - root.from);
                const next = Math.round(raw / root.step) * root.step;
                if (Math.abs(next - root.value) > root.step / 2)
                    root.changed(Number(next.toFixed(3)));
            }
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            width: 64
            horizontalAlignment: Text.AlignRight
            color: Theme.textMuted
            text: root.zero && root.value <= root.from ? root.zero : Math.round(root.value * 100) / 100 + root.unit
        }
    }
}

import QtQuick
import qs.platform.kde

// La rueda pasa de un idioma del teclado a otro.
WheelHandler {
    property real sum: 0
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        sum += event.angleDelta.y;
        if (Math.abs(sum) < 120)
            return;
        if (sum > 0)
            KeyboardLayouts.previous();
        else
            KeyboardLayouts.next();
        sum = 0;
    }
}

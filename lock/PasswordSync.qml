pragma Singleton
import QtQuick

// Lo escrito se ve igual en todos los monitores.
QtObject {
    property string password
    // Se usó el teclado, que llega a un solo monitor.
    signal typed
    signal dismissed
}

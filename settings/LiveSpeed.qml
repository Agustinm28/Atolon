import qs.config

// Velocidad de un fondo animado, escrita: el rango es muy amplio para un deslizador.
TextOption {
    id: root

    property real speed: 1
    signal picked(real value)

    function read(text: string): real {
        return /^\d{1,2}([.,]\d{1,2})?$/.test(text) ? Number(text.replace(",", ".")) : 0;
    }

    title: I18n.tr("Velocidad")
    note: I18n.tr("De 0.1 a 16; la normal es 1")
    fieldWidth: 90
    value: String(Math.round(speed * 100) / 100)
    accepts: text => read(text) >= 0.1 && read(text) <= 16
    onEdited: v => root.picked(read(v))
}

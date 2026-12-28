import QtQuick
import org.kde.milou as Milou

// Buscadores de Plasma: cuentas, conversiones y páginas de su configuración.
// Existe solo mientras se escribe en el menú, para no ocupar memoria.
Item {
    id: root

    required property string query
    // Resultado de una cuenta o conversión, o vacío.
    readonly property string answer: sum.results[0]?.text ?? units.results[0]?.text ?? ""
    // Al copiar una conversión, sin la unidad.
    readonly property string number: sum.results[0]?.text ?? answer.split(" ")[0]
    readonly property var settings: pages.results

    // Una cuenta tiene un número y una operación. «15% de 240» y «12 x 7» se
    // escriben como los entiende la calculadora.
    readonly property string calculation: {
        const text = query.replace(/^=/, "").replace(/([\d.,]+)\s*%\s*(?:de|of)\s+(.+)$/i, "($1/100)*($2)").replace(/(\d)\s*[x×]\s*(?=\d)/gi, "$1*").replace(/÷/g, "/");
        // Salvo las funciones, no lleva letras: «12-factor» no es una cuenta.
        const letters = /[a-záéíóúñ]/i.test(text.replace(/\b(sqrt|cbrt|sin|cos|tan|log|ln|abs|pi|e)\b/gi, ""));
        return !letters && /\d/.test(text) && /[-+*\/^%!(]/.test(text.slice(1)) ? text : "";
    }
    readonly property string conversion: {
        const parts = /^([\d.,]+\s*\S.*?)\s+(?:a|en|to|in|as|>)\s+(\S.*)$/i.exec(query);
        return parts ? parts[1] + " > " + parts[2] : "";
    }

    Runner { id: sum; singleRunner: "calculator"; queryString: root.calculation }
    Runner { id: units; singleRunner: "unitconverter"; queryString: root.conversion }
    Runner { id: pages; singleRunner: "krunner_systemsettings"; queryString: root.query.length > 1 ? root.query : "" }

    component Runner: Milou.ResultsModel {
        id: model
        property var results: []
        function read(): void {
            const found = [];
            for (let i = 0; i < rows.count; i++) {
                const row = rows.objectAt(i)?.model;
                if (row && queryString)
                    found.push({ text: row.display, note: row.subtext ?? "", icon: row.decoration, id: row.matchId });
            }
            results = found;
        }
        limit: 5
        onQueryStringChanged: if (!queryString) results = []
        property Instantiator rows: Instantiator {
            model: model
            delegate: QtObject { required property var model }
            onObjectAdded: Qt.callLater(model.read)
            onObjectRemoved: Qt.callLater(model.read)
        }
        property Connections changes: Connections {
            target: model
            function onDataChanged() { Qt.callLater(model.read); }
            function onModelReset() { Qt.callLater(model.read); }
        }
    }
}

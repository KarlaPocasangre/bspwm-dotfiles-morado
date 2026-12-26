import QtQuick 2.15
Rectangle { width: Math.round(f.width + 32 * s); height: Math.round(42 * s); radius: 21 * s; color: Qt.rgba(24/255, 22/255, 38/255, 0.78)
    Btn { anchors.fill: parent; curva: 21; aviso: (d.cronoVa ? "Pausar" : "Iniciar") + "  ·  clic derecho: a cero"; onClic: b.cronometro(false); onOtro: b.cronometro(true) }
    Row { id: f; anchors.centerIn: parent; spacing: 7 * s
        Trazo { c: "#c8adff"; anchors.verticalCenter: parent.verticalCenter; p: "M12 7v5l3 2 M12 3a9 9 0 1 0 0 18a9 9 0 0 0 0-18" }
        T { text: d.crono }
        Trazo { t: 16; anchors.verticalCenter: parent.verticalCenter; p: d.cronoVa ? "M9 6v12 M15 6v12" : "M8 5l11 7l-11 7z" } } }

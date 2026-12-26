import QtQuick 2.15
Rectangle {
    property bool poca: d.bat <= 15 && !d.carga
    width: Math.round(f.width + 22 * s); height: Math.round(42 * s); radius: (mini ? 21 : 16) * s; color: "#e60c0b14"
    Row { id: f; anchors.centerIn: parent; spacing: 4 * s
        Dato { visible: !mini; c: "#9dbcff"; aviso: "Volumen  ·  rueda: subir y bajar"; texto: d.mudo ? "mudo" : d.vol + "%"; onRueda: b.volumen(n * 5)
            p: d.mudo ? "M4 9v6h4l5 4V5L8 9z M17 10l4 4 M21 10l-4 4" : "M4 9v6h4l5 4V5L8 9z M17 9a4 4 0 0 1 0 6" }
        Dato { visible: !mini; c: d.wifi ? "#c8adff" : "#f7768e"; aviso: d.wifi ? "Wi-Fi conectado" : "Sin Wi-Fi"
            p: "M3 9a14 14 0 0 1 18 0 M7 13.5a8 8 0 0 1 10 0 M12 18h.01" + (d.wifi ? "" : " M4 20L20 4") }
        Dato { c: poca ? "#f7768e" : "#9dbcff"; tinta: poca ? "#f7768e" : "#d5dcfa"; texto: d.bat + "%"; aviso: d.carga ? "Conectada a la corriente" : "Con batería"
            p: "M2 7h17v10H2z M22 11v2" + (d.carga ? " M11.5 9l-3 3.2h4l-3 3" : d.bat > 65 ? " M6 10.5v3 M10 10.5v3 M14 10.5v3" : d.bat > 35 ? " M6 10.5v3 M10 10.5v3" : " M6 10.5v3") }
        Dato { c: "#c8adff"; texto: d.avisos; aviso: "Avisos y ajustes"; p: "M6 16V11a6 6 0 0 1 12 0v5l2 2H4z M10 21h4" }
    }
}

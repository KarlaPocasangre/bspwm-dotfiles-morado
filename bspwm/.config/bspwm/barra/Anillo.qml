import QtQuick 2.15
Btn { id: caja; property int n; property string texto; property color c; width: 44 * s; height: 40 * s; lado: true; onClic: b.accion("equipo")
    Canvas { id: k; width: 36 * s; height: width; anchors.centerIn: parent; property int n: caja.n; onNChanged: requestPaint()
        onPaint: { var g = getContext("2d"), r = width * 0.4, m = width / 2; g.reset(); g.lineWidth = width * 0.1; g.lineCap = "round"
            g.strokeStyle = "#3b3f5c"; g.beginPath(); g.arc(m, m, r, 0, 2 * Math.PI); g.stroke()
            if (n > 0) { g.strokeStyle = caja.c; g.beginPath(); g.arc(m, m, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.min(n, 100) / 100); g.stroke() } } }
    T { anchors.centerIn: parent; t: 9; font.bold: true; text: caja.texto } }

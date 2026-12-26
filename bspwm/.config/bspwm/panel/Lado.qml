import QtQuick 2.15
// Fondo oscuro con solo algunas esquinas redondeadas: arriba izq, arriba der, abajo der, abajo izq
Canvas {
    property var r: [0, 0, 0, 0]; property color tinta: Qt.rgba(16/255, 16/255, 26/255, 0.5)
    onRChanged: requestPaint()
    onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"), w = width, h = height, a = r; c.reset(); c.beginPath(); c.moveTo(a[0], 0)
        c.lineTo(w - a[1], 0); c.arcTo(w, 0, w, a[1], a[1]); c.lineTo(w, h - a[2]); c.arcTo(w, h, w - a[2], h, a[2])
        c.lineTo(a[3], h); c.arcTo(0, h, 0, h - a[3], a[3]); c.lineTo(0, a[0]); c.arcTo(0, 0, a[0], 0, a[0]); c.closePath()
        c.fillStyle = tinta; c.fill()
    }
}

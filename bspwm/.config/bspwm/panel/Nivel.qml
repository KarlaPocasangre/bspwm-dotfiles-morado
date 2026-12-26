import QtQuick 2.15
Tarjeta {
    id: n
    property string nombre; property string icono; property string clave; property string calla; property int valor; property bool mudo: false
    width: parent.width; height: 140 * s
    Boton { x: 14 * s; y: 18 * s; base: n.calla ? Qt.rgba(200/255, 173/255, 1, 0.14) : "transparent"; enabled: !!n.calla; opacity: 1; radius: 12 * s
        icono: n.icono; t: 22; tinta: "#9dbcff"; onPulsado: est.pulsar(n.calla) }
    Texto { x: 72 * s; y: 30 * s; t: 16; text: n.nombre }
    Texto { anchors.right: parent.right; anchors.rightMargin: 24 * s; y: 30 * s; t: 16; font.bold: true; text: n.mudo ? "Silenciado" : n.valor + "%" }
    Item { id: v; x: 24 * s; y: 76 * s; width: parent.width - 48 * s; height: 44 * s
        Rectangle { width: parent.width; height: 12 * s; radius: 6 * s; color: "#292e42"; anchors.verticalCenter: parent.verticalCenter
            Rectangle { width: parent.width * n.valor / 100; height: parent.height; radius: parent.radius; color: n.mudo ? "#565f89" : "#c8adff" } }
        Rectangle { width: 24 * s; height: 24 * s; radius: 8 * s; color: "#d5dcfa"; anchors.verticalCenter: parent.verticalCenter; x: (v.width - width) * n.valor / 100 }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; preventStealing: true
            function ir(x) { est.mover(n.clave, Math.round(Math.max(0, Math.min(1, (x - 12 * s) / (width - 24 * s))) * 100)) }
            onPressed: ir(mouse.x); onPositionChanged: if (pressed) ir(mouse.x)
            onWheel: est.mover(n.clave, n.valor + (wheel.angleDelta.y > 0 ? 5 : -5)) } }
}

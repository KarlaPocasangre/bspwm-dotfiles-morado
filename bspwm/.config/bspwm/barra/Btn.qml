import QtQuick 2.15
// Zona que se pulsa, con letrero al pasar el cursor
Item {
    id: caja
    property string aviso; property bool lado: false; property real curva: 11; property alias encima: m.containsMouse
    property color luz: Qt.rgba(1, 1, 1, 0.09)
    signal clic(); signal otro(); signal medio(); signal rueda(int n)
    onAvisoChanged: if (encima) mostrar()
    function mostrar() {
        var q = caja.mapToItem(null, lado ? caja.width : caja.width / 2, lado ? caja.height / 2 : caja.height)
        pista.poner(aviso, ventana, lado ? 68 * s : q.x, lado ? q.y : ventana.height + 8, lado)
    }
    Rectangle { anchors.fill: parent; radius: caja.curva * s; color: caja.luz; visible: m.containsMouse }
    MouseArea {
        id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onEntered: if (caja.aviso) caja.mostrar()
        onExited: pista.quitar()
        onClicked: { pista.quitar(); mouse.button == Qt.RightButton ? caja.otro() : mouse.button == Qt.MiddleButton ? caja.medio() : caja.clic() }
        onWheel: caja.rueda(wheel.angleDelta.y > 0 ? 1 : -1)
    }
}

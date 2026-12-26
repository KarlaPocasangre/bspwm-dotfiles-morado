import QtQuick 2.15

Item {
    id: accion
    property string icono
    property string texto
    property color tono: "#9dbcff"
    property real e: 1
    property string letra
    signal pulsado()
    width: fila.width; height: 34 * e
    activeFocusOnTab: true
    Keys.onReturnPressed: pulsado()
    Keys.onSpacePressed: pulsado()
    Rectangle { anchors.fill: parent; anchors.margins: -5 * e; radius: 7 * e; color: "transparent"
                border.color: "#9dbcff"; border.width: accion.activeFocus ? 2 : 0 }
    Row {
        id: fila
        spacing: 8 * e
        anchors.verticalCenter: parent.verticalCenter
        Text { text: accion.icono; color: accion.tono; font.family: accion.letra; font.pixelSize: 18 * e }
        Text { text: accion.texto; color: zona.containsMouse ? "#c8adff" : "#d5dcfa"; font.family: accion.letra; font.pixelSize: 15 * e }
    }
    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: accion.pulsado() }
}

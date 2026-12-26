import QtQuick 2.15
Rectangle {
    id: b
    property string icono; property real t: 20; property color tinta: "#d5dcfa"; property color base: Qt.rgba(200/255, 173/255, 1, 0.14)
    signal pulsado
    width: 44 * s; height: 44 * s; radius: 9 * s; opacity: enabled ? 1 : 0.4
    color: m.containsMouse ? Qt.lighter(base, 1.0) : base
    Rectangle { anchors.fill: parent; radius: parent.radius; color: "#ffffff"; opacity: m.pressed ? 0.16 : m.containsMouse ? 0.08 : 0 }
    Texto { anchors.centerIn: parent; text: b.icono; t: b.t; color: b.tinta }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
}

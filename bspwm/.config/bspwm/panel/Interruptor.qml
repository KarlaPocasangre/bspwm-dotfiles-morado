import QtQuick 2.15
Rectangle {
    id: i
    property string clave; property string nombre; property string si; property string no: si
    readonly property bool on: !!est.d[clave]
    readonly property color tinta: on ? "#16161e" : "#d5dcfa"
    radius: 14 * s; color: on ? "#c8adff" : Qt.rgba(16/255, 16/255, 26/255, 0.52)
    Behavior on color { ColorAnimation { duration: 140 } }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: "#ffffff"; opacity: m.pressed ? 0.16 : m.containsMouse ? 0.08 : 0 }
    Column { anchors.centerIn: parent; spacing: 5 * s
        Texto { anchors.horizontalCenter: parent.horizontalCenter; t: 23; color: i.tinta; text: i.on ? i.si : i.no }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; color: i.tinta; text: i.nombre } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: est.pulsar(i.clave) }
}

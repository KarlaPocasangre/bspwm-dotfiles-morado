import QtQuick 2.15
// Una tecla: tapa clara sobre un borde más oscuro, para que tenga relieve
Rectangle {
    property string letra; property bool guia: letra === "Super"
    width: Math.max(27 * s, l.width + 16 * s); height: 27 * s; radius: 8 * s
    color: guia ? "#6c57a6" : "#14131f"
    Rectangle { width: parent.width; height: parent.height - 3 * s; radius: parent.radius; color: guia ? "#b196ee" : "#37355a"
        Texto { id: l; anchors.centerIn: parent; t: 13; font.bold: true; color: guia ? "#16161e" : "#e4e8ff"; text: letra } }
}

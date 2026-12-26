import QtQuick 2.15
Marco {
    id: r
    property string actual; property int cual: 0
    readonly property var modos: [["extender", "Extender", "Usar las dos juntas", "1", "2"], ["monitor", "Solo el monitor", "Apaga la laptop", "1", ""],
                                  ["laptop", "Solo la laptop", "Apaga el monitor", "", "1"], ["duplicar", "Duplicar", "Lo mismo en ambas", "1", "1"]]
    function clave() { return modos[cual][0] }
    color: Qt.rgba(24/255, 22/255, 38/255, 0.72)
    width: 924 * s; height: 356 * s
    Texto { x: 24 * s; y: 22 * s; t: 24; font.bold: true; color: "#c8adff"; text: "Pantallas" }
    Row { x: 24 * s; y: 72 * s; spacing: 12 * s
        Repeater { model: r.modos
            Rectangle {
                id: k
                readonly property bool on: r.cual === index
                readonly property color luz: on ? "#c8adff" : "#8f8ab8"
                width: 210 * s; height: 212 * s; radius: 14 * s
                color: on ? Qt.rgba(200/255, 173/255, 1, 0.2) : Qt.rgba(16/255, 16/255, 26/255, 0.52)
                border.width: on ? 2 : 0; border.color: "#c8adff"
                Behavior on color { ColorAnimation { duration: 120 } }
                // Dibujo: monitor y laptop; la que se apaga queda solo en contorno
                Item { width: 150 * s; height: 82 * s; anchors.horizontalCenter: parent.horizontalCenter; y: 26 * s
                    Rectangle { id: mo; width: 92 * s; height: 58 * s; radius: 7 * s; border.width: 2; border.color: modelData[3] ? k.luz : "#4a4768"; color: modelData[3] ? k.luz : "transparent"
                        Texto { anchors.centerIn: parent; t: 22; font.bold: true; color: "#16161e"; text: modelData[3] } }
                    Rectangle { width: 6 * s; height: 11 * s; anchors.top: mo.bottom; anchors.horizontalCenter: mo.horizontalCenter; color: mo.border.color }
                    Rectangle { width: 38 * s; height: 4 * s; radius: 2 * s; y: 69 * s; anchors.horizontalCenter: mo.horizontalCenter; color: mo.border.color }
                    Rectangle { id: la; x: 100 * s; y: 33 * s; width: 46 * s; height: 31 * s; radius: 5 * s; border.width: 2; border.color: modelData[4] ? k.luz : "#4a4768"; color: modelData[4] ? k.luz : "transparent"
                        Texto { anchors.centerIn: parent; t: 16; font.bold: true; color: "#16161e"; text: modelData[4] } }
                    Rectangle { x: 94 * s; y: 68 * s; width: 58 * s; height: 5 * s; radius: 2.5 * s; color: la.border.color } }
                Texto { anchors.horizontalCenter: parent.horizontalCenter; y: 126 * s; t: 16; font.bold: true; text: modelData[1] }
                Texto { anchors.horizontalCenter: parent.horizontalCenter; y: 150 * s; t: 13; color: "#cdd4f2"; text: modelData[2] }
                Texto { visible: r.actual === modelData[0]; anchors.horizontalCenter: parent.horizontalCenter; y: 178 * s; t: 13; font.bold: true; color: "#9ece6a"; text: "󰄬 En uso" }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: r.cual = index; onClicked: { r.cual = index; est.pantalla(r.clave()) } }
            } } }
    Row { anchors.horizontalCenter: parent.horizontalCenter; y: 306 * s; spacing: 8 * s
        Tecla { letra: "←" } Tecla { letra: "→" } Texto { anchors.verticalCenter: parent.verticalCenter; color: "#cdd4f2"; text: "elegir"; rightPadding: 16 * s }
        Tecla { letra: "Enter" } Texto { anchors.verticalCenter: parent.verticalCenter; color: "#cdd4f2"; text: "aplicar"; rightPadding: 16 * s }
        Tecla { letra: "Esc" } Texto { anchors.verticalCenter: parent.verticalCenter; color: "#cdd4f2"; text: "cerrar" } }
}

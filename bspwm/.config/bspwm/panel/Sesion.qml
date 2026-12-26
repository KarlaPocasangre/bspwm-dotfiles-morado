import QtQuick 2.15
Marco {
    id: r
    property int cual: 0; property int ventanas: 0
    readonly property string cierra: !ventanas ? "No hay ventanas abiertas" : ventanas === 1 ? "Se cierra 1 ventana" : "Se cierran " + ventanas + " ventanas"
    readonly property var ops: [["bloquear", "Bloquear", "󰌾", "Pedirá tu contraseña", "Todo sigue abierto"], ["suspender", "Suspender", "󰤄", "Gasta muy poca batería", "Todo sigue abierto"],
        ["salir", "Cerrar sesión", "󰍃", "Vuelve al inicio de sesión", cierra], ["reiniciar", "Reiniciar", "󰜉", "Apaga y vuelve a encender", cierra], ["apagar", "Apagar", "󰐥", "Apaga la laptop del todo", cierra]]
    function clave() { return ops[cual][0] }
    function tinta(i) { return i === 4 ? "#ff9db0" : "#c8adff" }
    color: Qt.rgba(24/255, 22/255, 38/255, 0.78)
    width: 800 * s; height: 556 * s
    Image { x: 1; y: 1; width: parent.width - 2; height: 150 * s; source: "cabecera-ancha.png"; smooth: true; mipmap: true }
    Rectangle { x: 28 * s; y: 94 * s; width: 126 * s; height: width; radius: width / 2; color: "#1d1b2e"
        Caratula { anchors.centerIn: parent; width: 112 * s; height: 112 * s; radio: 56 * s; foto: est.d.perfil; nota: false } }
    Column { x: 174 * s; y: 162 * s; spacing: 3 * s
        Texto { t: 24; font.bold: true; text: est.d.usuario }
        Texto { t: 15; color: "#cdd4f2"; text: est.d.encendido ? "Encendido hace " + est.d.encendido : "" } }
    Rectangle { anchors.right: parent.right; anchors.rightMargin: 28 * s; y: 174 * s; width: nv.width + 28 * s; height: 36 * s; radius: 9 * s; color: Qt.rgba(200/255, 173/255, 1, 0.14)
        Texto { id: nv; anchors.centerIn: parent; text: r.ventanas === 1 ? "1 ventana abierta" : (r.ventanas || "Sin") + " ventanas abiertas" } }
    Row { x: 28 * s; y: 248 * s; spacing: 12 * s
        Repeater { model: r.ops
            Rectangle {
                readonly property bool on: r.cual === index
                width: 139.2 * s; height: 132 * s; radius: 14 * s; color: on ? r.tinta(index) : Qt.rgba(200/255, 173/255, 1, m.containsMouse ? 0.2 : 0.12)
                Behavior on color { ColorAnimation { duration: 120 } }
                Texto { anchors.horizontalCenter: parent.horizontalCenter; y: 22 * s; t: 44; color: parent.on ? "#16161e" : index === 4 ? "#ffb3c1" : "#d5dcfa"; text: modelData[2] }
                Texto { anchors.horizontalCenter: parent.horizontalCenter; y: 92 * s; t: 15; font.bold: true; color: parent.on ? "#16161e" : index === 4 ? "#ffb3c1" : "#d5dcfa"; text: modelData[1] }
                // El primer clic elige; otro sobre la elegida, o el botón de abajo, lo hace
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.on ? est.sesion(modelData[0]) : r.cual = index }
            } } }
    Rectangle { x: 28 * s; y: 400 * s; width: parent.width - 56 * s; height: 76 * s; radius: 12 * s; color: Qt.rgba(16/255, 16/255, 26/255, 0.5)
        Column { x: 20 * s; anchors.verticalCenter: parent.verticalCenter; spacing: 3 * s
            Texto { t: 16; font.bold: true; text: r.ops[r.cual][3] }
            Texto { color: "#cdd4f2"; text: r.ops[r.cual][4] } }
        Rectangle { anchors.right: parent.right; anchors.rightMargin: 14 * s; anchors.verticalCenter: parent.verticalCenter; width: bt.width + 44 * s; height: 46 * s; radius: 10 * s; color: Qt.lighter(r.tinta(r.cual), mb.containsMouse ? 1.08 : 1)
            Texto { id: bt; anchors.centerIn: parent; t: 15; font.bold: true; color: "#16161e"; text: r.ops[r.cual][1] }
            MouseArea { id: mb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: est.sesion(r.clave()) } } }
    Rectangle { y: 500 * s; x: 1; width: parent.width - 2; height: 1; color: Qt.rgba(200/255, 173/255, 1, 0.16) }
    Row { anchors.horizontalCenter: parent.horizontalCenter; y: 515 * s; spacing: 8 * s
        Tecla { letra: "←" } Tecla { letra: "→" } Texto { anchors.verticalCenter: parent.verticalCenter; color: "#cdd4f2"; text: "elegir"; rightPadding: 16 * s }
        Tecla { letra: "Enter" } Texto { anchors.verticalCenter: parent.verticalCenter; color: "#cdd4f2"; text: "aceptar"; rightPadding: 16 * s }
        Tecla { letra: "Esc" } Texto { anchors.verticalCenter: parent.verticalCenter; color: "#cdd4f2"; text: "cancelar" } }
}

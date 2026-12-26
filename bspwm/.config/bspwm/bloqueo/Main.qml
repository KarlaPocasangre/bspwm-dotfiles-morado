import QtQuick 2.15
import QtMultimedia 5.15

// Pantalla de bloqueo Morado. Solo dibuja: la contraseña la gestiona xsecurelock.
Rectangle {
    id: raiz
    color: "#16161e"
    property real e: 1
    readonly property string letra: fuente.name
    property date ahora: new Date()
    FontLoader { id: fuente; source: "letra-Regular.ttf" }
    FontLoader { source: "letra-Bold.ttf" }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: raiz.ahora = new Date() }

    Item {
        id: fondo
        anchors.fill: parent
        Image { anchors.fill: parent; source: "fondo.jpg"; fillMode: Image.PreserveAspectCrop }
        VideoOutput { anchors.fill: parent; source: video; fillMode: VideoOutput.PreserveAspectCrop; visible: puente.conVideo }
    }
    MediaPlayer { id: video; source: puente.conVideo ? "fondo.mp4" : ""; muted: true; autoPlay: true; loops: MediaPlayer.Infinite }

    Cristal {
        visible: puente.principal
        detras: fondo; radio: 13 * raiz.e; grosor: Math.max(1, 2 * raiz.e)
        linea: puente.estado === "error" ? "#ff9db0" : "#c8adff"
        width: 512 * raiz.e; height: col.height + 56 * raiz.e
        x: parent.width - width - 12 * raiz.e; y: 84 * raiz.e
        Column {
            id: col
            x: 36 * raiz.e; y: 30 * raiz.e; width: parent.width - 72 * raiz.e
            Row {
                x: -6 * raiz.e
                Text { text: Qt.formatTime(raiz.ahora, "hh"); color: "#d5dcfa"; font { family: raiz.letra; pixelSize: 124 * raiz.e; bold: true; letterSpacing: -6 * raiz.e } height: 116 * raiz.e; verticalAlignment: Text.AlignVCenter }
                Text { text: Qt.formatTime(raiz.ahora, ":mm"); color: "#c8adff"; font { family: raiz.letra; pixelSize: 124 * raiz.e; bold: true; letterSpacing: -6 * raiz.e } height: 116 * raiz.e; verticalAlignment: Text.AlignVCenter }
            }
            Item { width: 1; height: 10 * raiz.e }
            Text { text: raiz.ahora.toLocaleDateString(Qt.locale("es_SV"), "dddd d 'de' MMMM"); color: "#cdd4f2"; font.family: raiz.letra; font.pixelSize: 20 * raiz.e }
            Item { width: 1; height: 38 * raiz.e }
            Text { text: puente.nombre; color: "#d5dcfa"; font.family: raiz.letra; font.pixelSize: 26 * raiz.e; font.bold: true }
            Item { width: 1; height: 14 * raiz.e }
            Rectangle {
                width: col.width; height: 58 * raiz.e; radius: 9 * raiz.e; clip: true
                color: Qt.rgba(16/255, 16/255, 26/255, 0.5)
                border.color: "#9dbcff"; border.width: Math.max(1, 2 * raiz.e)
                Text { anchors { left: parent.left; leftMargin: 18 * raiz.e; verticalCenter: parent.verticalCenter }
                       visible: puente.puntos === 0
                       text: puente.estado === "error" ? "Escríbela otra vez" : "Escribe tu contraseña"
                       color: "#cdd4f2"; font.family: raiz.letra; font.pixelSize: 17 * raiz.e }
                Row {
                    anchors { left: parent.left; leftMargin: 18 * raiz.e; verticalCenter: parent.verticalCenter }
                    spacing: 11 * raiz.e
                    Repeater { model: Math.min(puente.puntos, 18); Rectangle { width: 11 * raiz.e; height: width; radius: width / 2; color: "#d5dcfa" } }
                    Rectangle { visible: puente.puntos > 0 && puente.estado !== "entrando"; width: 9 * raiz.e; height: 22 * raiz.e; color: "#c8adff"; anchors.verticalCenter: parent.verticalCenter }
                }
            }
            Item { width: 1; height: 14 * raiz.e }
            Text {
                height: 26 * raiz.e; font.family: raiz.letra; font.pixelSize: 16 * raiz.e; font.bold: true
                text: puente.estado === "error" ? "Contraseña incorrecta"
                    : puente.estado === "entrando" ? "Comprobando…"
                    : puente.mayus ? "Bloq Mayús está activado" : "Enter para desbloquear"
                color: puente.estado === "error" ? "#ff9db0" : puente.estado === "entrando" ? "#9dbcff" : puente.mayus ? "#e0af68" : "#cdd4f2"
            }
        }
    }
}

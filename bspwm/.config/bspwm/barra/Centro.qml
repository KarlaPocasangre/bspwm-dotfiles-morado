import QtQuick 2.15
Rectangle {
    id: caja
    property bool hay: !mini && d.titulo != ""
    width: Math.ceil(fila.width / 2 + 8 * s) * 2; height: Math.round(46 * s); radius: 16 * s
    color: Qt.rgba(12/255, 11/255, 20/255, 0.9)
    Row {
        id: fila; anchors.centerIn: parent; height: parent.height; spacing: 9 * s
        Btn { width: f.width + 12 * s; height: 34 * s; anchors.verticalCenter: parent.verticalCenter; aviso: "Abrir el tablero"; onClic: b.accion("tablero")
            T { id: f; anchors.centerIn: parent; font.bold: true; textFormat: Text.StyledText
                text: d.fecha + "&nbsp;&nbsp;<font color='#c8adff'>" + d.hora + "</font>" } }
        Rectangle { visible: caja.hay; width: 1; height: 18 * s; color: "#565f89"; anchors.verticalCenter: parent.verticalCenter }
        Item {
            visible: caja.hay; width: cancion.width; height: parent.height
            Row {
                id: cancion; anchors.centerIn: parent; spacing: 10 * s
                Item { width: 28 * s; height: width; anchors.verticalCenter: parent.verticalCenter
                    Rectangle { anchors.fill: parent; radius: 8 * s; color: "#292e42"; T { anchors.centerIn: parent; text: "󰝚"; color: "#c8adff" } }
                    // Las esquinas se recortan en un lienzo: sin máscaras, que con Intel fallan
                    Canvas { id: tapa; anchors.fill: parent; property string u: d.caratula
                        onUChanged: { if (u) loadImage(u); requestPaint() }
                        Component.onCompleted: if (u) loadImage(u)
                        onImageLoaded: requestPaint()
                        onPaint: { var g = getContext("2d"); g.reset(); if (!u || !isImageLoaded(u)) return
                            g.beginPath(); g.roundedRect(0, 0, width, height, 8 * s, 8 * s); g.clip(); g.drawImage(u, 0, 0, width, height) } } }
                Btn { width: Math.min(t.implicitWidth, 170 * s); height: 34 * s; luz: "transparent"; anchors.verticalCenter: parent.verticalCenter
                    aviso: d.titulo + (d.artista ? "  ·  " + d.artista : ""); onClic: b.accion("tablero"); onRueda: b.musica(n > 0 ? "previous" : "next")
                    T { id: t; anchors.fill: parent; text: d.titulo; textFormat: Text.PlainText; font.bold: true; elide: Text.ElideRight } }
                Row { id: onda; spacing: 3 * s; height: 16 * s; anchors.verticalCenter: parent.verticalCenter; property int paso: 0
                    Timer { interval: 110; repeat: true; running: caja.hay && d.suena; onTriggered: onda.paso++ }
                    Repeater { model: 5; Rectangle { width: 3 * s; radius: 1.5 * s; color: "#c8adff"; anchors.verticalCenter: parent.verticalCenter
                        height: (d.suena ? 4 + 12 * Math.abs(Math.sin(onda.paso * 0.45 + index * 1.9)) : 4) * s } } }
                Btn { width: 32 * s; height: 34 * s; anchors.verticalCenter: parent.verticalCenter; aviso: d.suena ? "Pausar" : "Reproducir"; onClic: b.musica("play-pause")
                    Trazo { anchors.centerIn: parent; p: d.suena ? "M9 6v12 M15 6v12" : "M8 5l11 7l-11 7z" } }
            }
        }
        Rectangle { visible: uso.visible; width: 1; height: 18 * s; color: "#565f89"; anchors.verticalCenter: parent.verticalCenter }
        Btn {
            id: uso; visible: !mini && d.uso.length > 0; width: 84 * s; height: 34 * s; luz: "transparent"; anchors.verticalCenter: parent.verticalCenter
            aviso: "Claude: " + d.uso.map(function(u) { return u.n + " " + u.p + " %" }).join("  ·  ")
            Column { anchors.verticalCenter: parent.verticalCenter; spacing: 3 * s
                Repeater { model: d.uso
                    Row { spacing: 6 * s; height: 12 * s
                        T { t: 11; width: 16 * s; height: parent.height; text: modelData.n }
                        Rectangle { width: 62 * s; height: 6 * s; radius: 3 * s; color: "#292e42"; anchors.verticalCenter: parent.verticalCenter
                            Rectangle { height: parent.height; radius: parent.radius; width: parent.width * Math.min(100, modelData.p) / 100
                                color: modelData.p >= 90 ? "#f7768e" : modelData.p >= 75 ? "#e0af68" : "#c8adff" } } } } }
        }
    }
}

import QtQuick 2.15
Marco {
    id: r
    property int salto: 0; property int sel: 0
    property date ahora: new Date()
    property var e: est.d
    readonly property var a: e.clima ? e.clima.cinco[Math.min(sel, e.clima.cinco.length - 1)] : null
    readonly property var mes: new Date(ahora.getFullYear(), ahora.getMonth() + salto, 1)
    color: Qt.rgba(24/255, 22/255, 38/255, 0.8)
    width: 1120 * s; height: 562 * s
    Timer { interval: 1000; running: true; repeat: true; onTriggered: { var n = new Date(); if (n.getMinutes() !== r.ahora.getMinutes()) r.ahora = n } }

    // --- Calendario
    Caja { x: 18 * s; y: 18 * s; width: 330 * s; height: 424 * s
        Boton { x: 12 * s; y: 10 * s; width: 38 * s; height: 38 * s; icono: "󰅁"; t: 22; onPulsado: r.salto-- }
        Boton { x: parent.width - 50 * s; y: 10 * s; width: 38 * s; height: 38 * s; icono: "󰅂"; t: 22; onPulsado: r.salto++ }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; y: 19 * s; t: 16; font.bold: true; color: "#c8adff"; text: r.mes.toLocaleDateString(Qt.locale("es_SV"), "MMMM yyyy")
            MouseArea { anchors.fill: parent; onClicked: r.salto = 0 } }
        Row { x: 18 * s; y: 64 * s; Repeater { model: ["lu", "ma", "mi", "ju", "vi", "sá", "do"]
            Texto { width: 42 * s; horizontalAlignment: Text.AlignHCenter; t: 13; text: modelData; color: "#9dbcff" } } }
        Grid { x: 18 * s; y: 92 * s; columns: 7
            readonly property real alto: ((r.mes.getDay() + 6) % 7 + new Date(r.mes.getFullYear(), r.mes.getMonth() + 1, 0).getDate() > 35 ? 53 : 63) * s
            Repeater { model: 42
                Item {
                    readonly property int n: index - (r.mes.getDay() + 6) % 7 + 1
                    readonly property bool vale: n > 0 && n <= new Date(r.mes.getFullYear(), r.mes.getMonth() + 1, 0).getDate()
                    readonly property bool hoy: vale && r.salto === 0 && n === r.ahora.getDate()
                    width: 42 * s; height: parent.alto
                    Rectangle { anchors.centerIn: parent; width: 36 * s; height: 36 * s; radius: 9 * s; color: "#c8adff"; visible: parent.hoy }
                    Texto { anchors.centerIn: parent; visible: parent.vale; text: parent.n; t: 14.5; font.bold: parent.hoy; color: parent.hoy ? "#16161e" : index % 7 > 4 ? "#ff9db0" : "#d5dcfa" } } } }
    }

    // --- Esfera
    Item { id: centro; x: 362 * s; y: 18 * s; width: 396 * s; height: 424 * s
        readonly property var on: est.ondas
        property real bajo: (on[1] + on[2] + on[3] + on[4] + on[5]) / 5
        Behavior on bajo { NumberAnimation { duration: 70 } }
        Canvas { id: arco; width: parent.width; height: 200 * s; renderStrategy: Canvas.Cooperative
            readonly property string clave: (r.a ? r.a.sale + r.a.pone : "") + r.sel + r.ahora.getHours() + r.ahora.getMinutes() + s
            onClaveChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"), cx = width / 2, cy = 186 * s, R = 170 * s; c.reset(); if (!r.a) return
                var m = function(t) { var p = t.split(":"); return p[0] * 60 + +p[1] }, a = m(r.a.sale), b = m(r.a.pone), n = r.ahora.getHours() * 60 + r.ahora.getMinutes()
                var k = r.sel ? 1 : n < a || n > b ? 0 : (n - a) / (b - a)
                c.fillStyle = "rgba(200,173,255,0.5)"
                for (var i = 0; i <= 56; i++) { var g = Math.PI * (1 + i / 56); c.beginPath(); c.arc(cx + R * Math.cos(g), cy + R * Math.sin(g), 1.3 * s, 0, 7); c.fill() }
                if (k > 0) { c.strokeStyle = "#ffc48f"; c.lineWidth = 3 * s; c.beginPath(); c.arc(cx, cy, R, Math.PI, Math.PI * (1 + k)); c.stroke() }
                var p = function(g, col, q) { c.fillStyle = col; c.beginPath(); c.arc(cx + R * Math.cos(g), cy + R * Math.sin(g), q * s, 0, 7); c.fill() }
                p(Math.PI, "#ffc48f", 5); p(2 * Math.PI, "#9dbcff", 5); if (k > 0 && k < 1) p(Math.PI * (1 + k), "#ffd9a0", 8)
            } }
        Texto { x: 0; y: 224 * s; width: 56 * s; horizontalAlignment: Text.AlignHCenter; color: "#ffd0a8"; text: r.a ? r.a.sale : "" }
        Texto { x: 340 * s; y: 224 * s; width: 56 * s; horizontalAlignment: Text.AlignHCenter; color: "#b9ceff"; text: r.a ? r.a.pone : "" }
        Item { x: 198 * s; y: 186 * s                 // el centro de la esfera
            Repeater { model: 80                       // graves abajo, agudos arriba, igual a los dos lados
                Item { rotation: 180 + (index % 2 ? 1 : -1) * (Math.floor(index / 2) + 0.5) * 4.5
                    readonly property real v: centro.on[Math.floor(index / 2)]
                    Rectangle { antialiasing: true; width: 5 * s; height: Math.max(width, v * 18 * s); x: -width / 2; y: -(136 * (1 + 0.025 * centro.bajo)) * s - height; radius: width / 2; visible: v > 0.03
                        color: Qt.rgba((200 - 43 * index / 80) / 255, (173 + 15 * index / 80) / 255, 1, 0.95) } } }
            Item { x: -132 * s; y: -132 * s; width: 264 * s; height: width; scale: 1 + 0.03 * centro.bajo
                Image { anchors.fill: parent; source: "esfera.png"; smooth: true; mipmap: true }
                Rectangle { anchors.fill: parent; radius: width / 2; antialiasing: true; color: Qt.rgba(20/255, 18/255, 34/255, 0.74 - 0.16 * centro.bajo); border.width: 2; border.color: Qt.rgba(200/255, 173/255, 1, 0.55 + 0.45 * centro.bajo) } }
            Column { x: -110 * s; width: 220 * s; anchors.verticalCenter: parent.top; visible: !!r.a; spacing: 1 * s
                Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; t: 44; color: "#7dcfff"; text: r.a ? r.a.gi : ""; lineHeight: 0.9 }
                Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; t: 64; font.bold: true; font.letterSpacing: -3 * s; color: "#ffffff"; text: r.a ? r.a.grande : ""; lineHeight: 0.94 }
                Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; t: 16; font.bold: true; color: "#ffffff"; text: r.a ? r.a.cielo : "" }
                Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; t: 13.5; text: r.a ? r.a.sub : "" } }
            Texto { anchors.centerIn: parent; visible: !r.a; text: "Sin datos del clima" } }
        Caja { y: 356 * s; width: parent.width; height: 68 * s; color: Qt.rgba(16/255, 16/255, 26/255, 0.5)
            Repeater { model: [["Lluvia", "lluvia", 20], ["Viento", "viento", 116], ["Humedad", "hum", 222], ["UV máx.", "uv", 316]]
                Column { x: modelData[2] * s; anchors.verticalCenter: parent.verticalCenter; spacing: 3 * s
                    Texto { t: 13; color: "#cdd4f2"; text: modelData[0] }
                    Texto { t: 16; font.bold: true; text: r.a ? r.a[modelData[1]] : "–" } } } }
    }

    // --- Días
    Caja { x: 772 * s; y: 18 * s; width: 330 * s; height: 424 * s
        Texto { x: 22 * s; y: 18 * s; width: parent.width - 44 * s; elide: Text.ElideRight; t: 15; font.bold: true; text: r.e.clima ? r.e.clima.ciudad : "Clima sin configurar" }
        Repeater { model: r.e.clima ? r.e.clima.cinco : []
            Rectangle {
                readonly property bool on: r.sel === index
                x: 10 * s; y: (50 + index * 73) * s; width: 310 * s; height: 69 * s; radius: 9 * s; color: on ? "#c8adff" : Qt.rgba(200/255, 173/255, 1, m.containsMouse ? 0.1 : 0)
                Behavior on color { ColorAnimation { duration: 120 } }
                Texto { x: 12 * s; anchors.verticalCenter: parent.verticalCenter; t: 15; font.bold: true; color: on ? "#16161e" : "#d5dcfa"; text: modelData.d }
                Texto { x: 54 * s; anchors.verticalCenter: parent.verticalCenter; t: 27; color: on ? "#16161e" : "#7dcfff"; text: modelData.i }
                Texto { x: 88 * s; width: 34 * s; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; t: 15; color: on ? "#2b2340" : "#cdd4f2"; text: modelData.mn }
                Rectangle { x: 134 * s; anchors.verticalCenter: parent.verticalCenter; width: 122 * s; height: 16 * s; radius: 8 * s; color: "#1d1b2e"
                    Rectangle { x: 5 * s; y: 5 * s; width: 112 * s; height: 6 * s; radius: 3 * s; color: Qt.rgba(120/255, 115/255, 160/255, 0.4)
                        Rectangle { x: modelData.izq * parent.width; width: Math.max(height, modelData.anc * parent.width); height: parent.height; radius: parent.radius
                            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#9dbcff" } GradientStop { position: 1; color: "#ff9e64" } } } } }
                Texto { x: 264 * s; width: 36 * s; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; t: 15; font.bold: true; color: on ? "#16161e" : "#d5dcfa"; text: modelData.mx }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.sel = index } } }
    }

    // --- Hora y música
    Caja { x: 18 * s; y: 456 * s; width: 1084 * s; height: 88 * s
        Row { id: hora; x: 20 * s; anchors.verticalCenter: parent.verticalCenter
            Texto { text: Qt.formatTime(r.ahora, "hh"); t: 46; font.bold: true; font.letterSpacing: -2 * s; color: "#ffffff" }
            Texto { text: Qt.formatTime(r.ahora, ":mm"); t: 46; font.bold: true; font.letterSpacing: -2 * s; color: "#c8adff" } }
        Texto { anchors.left: hora.right; anchors.leftMargin: 22 * s; anchors.verticalCenter: parent.verticalCenter; t: 15; text: r.ahora.toLocaleDateString(Qt.locale("es_SV"), "dddd d 'de' MMMM") }
        Caratula { id: disco; x: 520 * s; anchors.verticalCenter: parent.verticalCenter; width: 56 * s; height: 56 * s; radio: 9 * s; foto: r.e.caratula || "" }
        Column { x: 592 * s; anchors.verticalCenter: parent.verticalCenter; width: 298 * s; spacing: 3 * s
            Texto { width: parent.width; elide: Text.ElideRight; t: 15; font.bold: true; text: r.e.titulo || "No suena nada" }
            Texto { width: parent.width; elide: Text.ElideRight; t: 13; color: "#cdd4f2"; text: r.e.titulo ? r.e.artista : "Pon música y la esfera la seguirá" }
            Item { width: parent.width; height: 9 * s; visible: !!r.e.titulo
                Rectangle { y: 4 * s; width: parent.width; height: 4 * s; radius: 2 * s; color: Qt.rgba(120/255, 115/255, 160/255, 0.4)
                    Rectangle { width: parent.width * r.e.avance; height: parent.height; radius: parent.radius; color: "#c8adff" } } } }
        Row { anchors.right: parent.right; anchors.rightMargin: 20 * s; anchors.verticalCenter: parent.verticalCenter; spacing: 10 * s; enabled: !!r.e.titulo
            Boton { width: 42 * s; height: 40 * s; icono: "󰒮"; onPulsado: est.musica("previous") }
            Boton { width: 58 * s; height: 40 * s; base: "#c8adff"; tinta: "#16161e"; icono: r.e.suena ? "󰏤" : "󰐊"; onPulsado: est.musica("play-pause") }
            Boton { width: 42 * s; height: 40 * s; icono: "󰒭"; onPulsado: est.musica("next") } }
    }
}

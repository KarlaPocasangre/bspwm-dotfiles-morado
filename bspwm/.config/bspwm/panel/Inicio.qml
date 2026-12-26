import QtQuick 2.15
Marco {
    id: r
    property var e: est.d
    property string ver: "Inicio"
    property date ahora: new Date()
    readonly property color gris: "#cdd4f2"
    readonly property var loc: Qt.locale("es_SV")
    color: Qt.rgba(24/255, 22/255, 38/255, 0.66)
    width: 652 * s; height: 532 * s
    Timer { interval: 1000; running: r.visible; repeat: true; triggeredOnStart: true; onTriggered: r.ahora = new Date() }
    // Pestañas
    Tarjeta { x: 16 * s; y: 16 * s; width: 60 * s; height: parent.height - 32 * s
        Column { x: 8 * s; y: 8 * s; spacing: 8 * s
            Repeater { model: [["Inicio", "󰋜"], ["Música", "󰝚"], ["Sonido y brillo", "󰕾"], ["Sistema", "󰍛"], ["Clima", "󰖐"], ["Avisos", "󰂚"]]
                Boton { radius: 12 * s; t: 22; icono: modelData[1]; base: r.ver === modelData[0] ? "#c8adff" : "transparent"; tinta: r.ver === modelData[0] ? "#16161e" : "#d5dcfa"
                    onPulsado: r.ver = modelData[0]
                    Rectangle { visible: index === 5 && r.e.cuantos > 0 && r.ver !== "Avisos"; x: 29 * s; y: 8 * s; width: 8 * s; height: 8 * s; radius: 4 * s; color: "#9dbcff" } } } } }
    Texto { x: 92 * s; y: 24 * s; t: 22; font.bold: true; color: "#c8adff"; text: r.ver }
    Row { anchors.right: parent.right; anchors.rightMargin: 16 * s; y: 16 * s; spacing: 10 * s
        Boton { radius: 12 * s; icono: "󰒓"; onPulsado: est.accion("config") }
        Boton { radius: 12 * s; icono: "󰐥"; onPulsado: est.accion("apagar") }
        Boton { radius: 12 * s; icono: "󰅖"; onPulsado: est.accion("cerrar") } }
    Item {
        id: c
        x: 92 * s; y: 72 * s; width: 544 * s; height: 444 * s
        // Inicio
        Item { anchors.fill: parent; visible: r.ver === "Inicio"
            Tarjeta { width: parent.width; height: 156 * s
                Rectangle { x: 20 * s; y: 20 * s; width: 116 * s; height: 116 * s; radius: width / 2; color: "#c8adff"
                    Caratula { anchors.fill: parent; anchors.margins: 2 * s; radio: width / 2; nota: false; foto: r.e.perfil } }
                Column { x: 158 * s; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 174 * s; spacing: 3 * s
                    Texto { t: 24; font.bold: true; text: r.e.usuario; bottomPadding: 3 * s }
                    Texto { color: r.gris; text: "Encendido hace " + r.e.encendido }
                    Texto { color: r.gris; text: r.e.sistema }
                    Texto { color: r.gris; text: r.e.gestor } } }
            Tarjeta { y: 168 * s; width: 316 * s; height: 188 * s
                Caratula { x: 16 * s; y: 16 * s; width: 72 * s; height: 72 * s; foto: r.e.caratula || "" }
                Column { x: 102 * s; y: 18 * s; width: parent.width - 118 * s; spacing: 3 * s
                    Texto { width: parent.width; elide: Text.ElideRight; t: 16; font.bold: true; text: r.e.titulo || "No suena nada" }
                    Texto { width: parent.width; elide: Text.ElideRight; color: r.gris; text: r.e.titulo ? r.e.artista : "Pon música" }
                    Texto { color: r.gris; visible: !!r.e.titulo; text: r.e.suena ? "Sonando" : "En pausa" } }
                Mandos { x: 16 * s; anchors.bottom: parent.bottom; anchors.bottomMargin: 16 * s }
                Texto { anchors.right: parent.right; anchors.rightMargin: 14 * s; anchors.bottom: parent.bottom; anchors.bottomMargin: 29 * s; t: 13; color: r.gris; text: r.e.largo ? r.e.va + "/" + r.e.largo : "" } }
            Tarjeta { y: 368 * s; width: 316 * s; height: 76 * s
                Texto { x: 16 * s; anchors.verticalCenter: parent.verticalCenter; t: 38; font.bold: true; textFormat: Text.StyledText
                    text: Qt.formatTime(r.ahora, "HH") + "<font color='#c8adff'>:" + Qt.formatTime(r.ahora, "mm") + "</font>" }
                Column { x: 148 * s; width: parent.width - 158 * s; anchors.verticalCenter: parent.verticalCenter; spacing: 2 * s
                    Texto { text: r.ahora.toLocaleDateString(r.loc, "ddd d MMM").replace(/\./g, "") }
                    Row { spacing: 7 * s; visible: !!r.e.clima
                        Texto { t: 16; color: "#7dcfff"; text: r.e.clima ? r.e.clima.icono : "" }
                        Texto { color: r.gris; text: r.e.clima ? r.e.clima.grados + " " + r.e.clima.cielo.replace("Algo nublado", "Nubes") : "" } } } }
            Grid { x: 328 * s; y: 168 * s; columns: 2; spacing: 12 * s
                Interruptor { width: 102 * s; height: 84 * s; clave: "wifi"; nombre: "Wi-Fi"; si: "󰖩"; no: "󰖪" }
                Interruptor { width: 102 * s; height: 84 * s; clave: "bt"; nombre: "Bluetooth"; si: "󰂯"; no: "󰂲" }
                Interruptor { width: 102 * s; height: 84 * s; clave: "cafe"; nombre: "Cafeína"; si: "󰅶" }
                Interruptor { width: 102 * s; height: 84 * s; clave: "noche"; nombre: "Nocturna"; si: "󰖔" } }
            Interruptor { x: 328 * s; y: 360 * s; width: 216 * s; height: 84 * s; clave: "dnd"; nombre: "No molestar"; si: "󰂛"; no: "󰂚" }
        }
        // Música
        Tarjeta { anchors.fill: parent; visible: r.ver === "Música"
            Caratula { anchors.horizontalCenter: parent.horizontalCenter; y: 26 * s; width: 204 * s; height: width; foto: r.e.caratula || "" }
            Texto { x: 28 * s; y: 244 * s; width: parent.width - 56 * s; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; t: 20; font.bold: true; text: r.e.titulo || "No suena nada" }
            Texto { x: 28 * s; y: 274 * s; width: parent.width - 56 * s; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; color: r.gris; text: r.e.titulo ? r.e.artista : "Pon música y saldrá aquí" }
            Rectangle { x: 28 * s; y: 314 * s; width: parent.width - 56 * s; height: 8 * s; radius: 4 * s; color: "#292e42"
                Rectangle { width: parent.width * r.e.avance; height: parent.height; radius: parent.radius; color: "#c8adff" } }
            Texto { x: 28 * s; y: 330 * s; color: r.gris; text: r.e.va }
            Texto { anchors.right: parent.right; anchors.rightMargin: 28 * s; y: 330 * s; color: r.gris; text: r.e.largo }
            Mandos { anchors.horizontalCenter: parent.horizontalCenter; y: 372 * s; spacing: 14 * s } }
        // Sonido y brillo
        Column { anchors.fill: parent; visible: r.ver === "Sonido y brillo"; spacing: 12 * s
            Nivel { nombre: "Volumen"; clave: "vol"; calla: "mudo"; valor: r.e.vol; mudo: r.e.mudo; icono: r.e.mudo ? "󰝟" : "󰕾" }
            Nivel { nombre: "Micrófono"; clave: "micn"; calla: "mic"; valor: r.e.micn; mudo: !r.e.mic; icono: r.e.mic ? "󰍬" : "󰍭" }
            Nivel { nombre: "Brillo"; clave: "bri"; valor: r.e.bri; icono: "󰃠" } }
        // Sistema
        Item { anchors.fill: parent; visible: r.ver === "Sistema"
            Tarjeta { width: parent.width; height: 348 * s
                Column { x: 24 * s; y: 22 * s; width: parent.width - 48 * s; spacing: 22 * s
                    Repeater { model: [["Procesador", r.e.cpu + "%", r.e.cpu, "#ff9e64"], ["Memoria", r.e.ramt, r.e.ram, "#c8adff"], ["Disco", r.e.discot, r.e.disco, "#9dbcff"],
                                       ["Temperatura", r.e.calor + "°", r.e.calor, r.e.calor > 80 ? "#f7768e" : "#9ece6a"], ["Batería", r.e.batt, r.e.bat, "#7dcfff"]]
                        Item { width: parent.width; height: 43 * s
                            Texto { t: 16; text: modelData[0] }
                            Texto { anchors.right: parent.right; t: 16; font.bold: true; text: modelData[1] }
                            Rectangle { y: 32 * s; width: parent.width; height: 10 * s; radius: 5 * s; color: "#292e42"
                                Rectangle { width: parent.width * Math.min(100, modelData[2]) / 100; height: parent.height; radius: parent.radius; color: modelData[3] } } } } } }
            Interruptor { y: 360 * s; width: 266 * s; height: 84 * s; clave: "fondo"; nombre: "Fondo animado"; si: "󰋩" }
            Interruptor { x: 278 * s; y: 360 * s; width: 266 * s; height: 84 * s; clave: "barras"; nombre: "Barras de música"; si: "󰺢" }
        }
        // Clima
        Item { anchors.fill: parent; visible: r.ver === "Clima"
            Tarjeta { width: parent.width; height: 180 * s
                Texto { x: 30 * s; anchors.verticalCenter: parent.verticalCenter; t: 84; color: "#7dcfff"; text: r.e.clima ? r.e.clima.icono : "󰖐" }
                Column { x: 150 * s; anchors.verticalCenter: parent.verticalCenter; spacing: 2 * s
                    Texto { t: 52; font.bold: true; text: r.e.clima ? r.e.clima.grados : "--" }
                    Texto { t: 16; text: r.e.clima ? r.e.clima.cielo + ", " + r.e.clima.ciudad : "Sin conexión" } } }
            Tarjeta { y: 192 * s; width: parent.width; height: 252 * s
                Column { x: 24 * s; y: 10 * s; width: parent.width - 48 * s
                    Repeater { model: r.e.clima ? r.e.clima.dias : []
                        Item { width: parent.width; height: 58 * s
                            Texto { anchors.verticalCenter: parent.verticalCenter; t: 16; text: modelData.n }
                            Texto { anchors.right: parent.right; anchors.rightMargin: 130 * s; anchors.verticalCenter: parent.verticalCenter; t: 24; color: modelData.sol ? "#e0af68" : "#7dcfff"; text: modelData.i }
                            Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; t: 16; font.bold: true; text: modelData.g + " / " + modelData.m } } } } } }
        // Avisos
        Item { anchors.fill: parent; visible: r.ver === "Avisos"
            Tarjeta { anchors.fill: parent; visible: !r.e.cuantos
                Texto { anchors.centerIn: parent; t: 16; color: r.gris; text: "No tienes avisos" } }
            Boton { visible: r.e.cuantos > 0; width: parent.width; radius: 12 * s; icono: "Borrar todo"; t: 14; onPulsado: est.vaciar() }
            ListView {
                id: l
                y: 56 * s; width: parent.width; height: parent.height - y; clip: true; spacing: 8 * s; model: r.e.avisos; boundsBehavior: Flickable.StopAtBounds; interactive: contentHeight > height
                delegate: Tarjeta {
                    width: l.width; height: Math.max(60 * s, q.y + (q.visible ? q.height : -4 * s) + 14 * s)
                    Rectangle { x: 16 * s; y: 19 * s; width: 10 * s; height: 10 * s; radius: 3 * s; color: modelData.urgente ? "#f7768e" : "#9dbcff" }
                    Texto { x: 40 * s; y: 13 * s; width: parent.width - 156 * s; elide: Text.ElideRight; t: 16; font.bold: true; text: modelData.t }
                    Texto { anchors.right: parent.right; anchors.rightMargin: 60 * s; y: 16 * s; t: 13; color: r.gris; text: modelData.h }
                    Texto { id: q; x: 40 * s; y: 38 * s; width: parent.width - 104 * s; visible: !!modelData.m; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; color: r.gris; text: modelData.m }
                    Boton { anchors.right: parent.right; anchors.rightMargin: 8 * s; y: 8 * s; radius: 12 * s; base: "transparent"; tinta: r.gris; icono: "󰅖"; t: 17; onPulsado: est.quitar(modelData.id) } } }
        }
    }
}

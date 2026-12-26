import QtQuick 2.15
import QtMultimedia 5.15

Rectangle {
    id: raiz
    width: 1920; height: 1080
    color: "#16161e"

    readonly property real e: Math.min(width / 1920, height / 1080)
    readonly property string letra: fuente.name
    property string estado: config.demo || "vacio"      // vacio, error, entrando
    property int sesion: 0
    property var nombres: []
    property string bateria: ""
    property date ahora: new Date()

    FontLoader { id: fuente; source: "letra-Regular.ttf" }
    FontLoader { source: "letra-Bold.ttf" }

    function entrar() {
        if (estado === "entrando") return
        estado = "entrando"
        sddm.login(usuario.nombre, clave.text, sesion)
    }
    function leerBateria() {
        var r = new XMLHttpRequest()
        r.onreadystatechange = function() { if (r.readyState === XMLHttpRequest.DONE) raiz.bateria = r.responseText.trim() }
        r.open("GET", "file://" + config.bateria); r.send()
    }

    Connections {
        target: sddm
        function onLoginFailed() { raiz.estado = "error"; clave.text = ""; clave.forceActiveFocus() }
    }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: raiz.ahora = new Date() }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: raiz.leerBateria() }

    // Sesiones y usuario
    Repeater { model: sessionModel; Item { Component.onCompleted: { var l = raiz.nombres; l[index] = model.name; raiz.nombres = l.slice() } } }
    Repeater {
        id: usuario
        property string nombre: userModel.lastUser
        property string visto: ""
        model: userModel
        Item { Component.onCompleted: {
            if (usuario.nombre === "") usuario.nombre = model.name
            if (usuario.nombre === model.name) usuario.visto = model.realName || model.name
        } }
    }
    Component.onCompleted: {
        sesion = sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
        if (userModel.lastUser === "")
            for (var i = 0; i < nombres.length; i++) if (nombres[i] === "bspwm") sesion = i
        clave.forceActiveFocus()
    }

    // Fondo: imagen fija debajo por si el video no carga
    Item {
        id: fondo
        anchors.fill: parent
        Image { anchors.fill: parent; source: config.imagen; fillMode: Image.PreserveAspectCrop }
        VideoOutput { anchors.fill: parent; source: video; fillMode: VideoOutput.PreserveAspectCrop }
    }
    MediaPlayer { id: video; source: config.video; muted: true; autoPlay: true; loops: MediaPlayer.Infinite }

    Item {
        id: capa
        anchors.fill: parent
        visible: primaryScreen

        Cristal {
            id: barra
            detras: fondo; tinte: 0.76; radio: 11 * raiz.e
            x: 12 * raiz.e; y: 10 * raiz.e; width: parent.width - 24 * raiz.e; height: 48 * raiz.e

            Rectangle {
                id: boton
                x: 7 * raiz.e; anchors.verticalCenter: parent.verticalCenter
                width: rotulo.width + 28 * raiz.e; height: 34 * raiz.e; radius: 7 * raiz.e; color: "#c8adff"
                activeFocusOnTab: true
                border.color: "#d5dcfa"; border.width: activeFocus ? 2 : 0
                Keys.onReturnPressed: menu.visible = !menu.visible
                Keys.onSpacePressed: menu.visible = !menu.visible
                Keys.onDownPressed: raiz.sesion = (raiz.sesion + 1) % raiz.nombres.length
                Keys.onUpPressed: raiz.sesion = (raiz.sesion + raiz.nombres.length - 1) % raiz.nombres.length
                Text { id: rotulo; anchors.centerIn: parent; text: "Sesión: " + (raiz.nombres[raiz.sesion] || "") + " ▾"
                       color: "#16161e"; font.family: raiz.letra; font.pixelSize: 15 * raiz.e; font.bold: true }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: menu.visible = !menu.visible }
            }
            Row {
                anchors { right: parent.right; rightMargin: 18 * raiz.e; verticalCenter: parent.verticalCenter }
                spacing: 28 * raiz.e
                Row {
                    visible: raiz.bateria !== ""; spacing: 8 * raiz.e; anchors.verticalCenter: parent.verticalCenter
                    Text { text: "\uf240"; color: "#9ece6a"; font.family: raiz.letra; font.pixelSize: 18 * raiz.e }
                    Text { text: raiz.bateria + "%"; color: "#d5dcfa"; font.family: raiz.letra; font.pixelSize: 15 * raiz.e }
                }
                Accion { e: raiz.e; letra: raiz.letra; icono: "\uf186"; texto: "Suspender"; onPulsado: sddm.suspend() }
                Accion { e: raiz.e; letra: raiz.letra; icono: "\uf01e"; texto: "Reiniciar"; onPulsado: sddm.reboot() }
                Accion { e: raiz.e; letra: raiz.letra; icono: "\uf011"; tono: "#f7768e"; texto: "Apagar"; onPulsado: sddm.powerOff() }
            }
        }

        Cristal {
            id: tarjeta
            detras: fondo; radio: 13 * raiz.e; grosor: Math.max(1, 2 * raiz.e)
            linea: raiz.estado === "error" ? "#ff9db0" : "#c8adff"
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
                Text { text: usuario.visto.charAt(0).toUpperCase() + usuario.visto.slice(1); color: "#d5dcfa"; font.family: raiz.letra; font.pixelSize: 26 * raiz.e; font.bold: true }
                Item { width: 1; height: 14 * raiz.e }
                Row {
                    spacing: 10 * raiz.e
                    Rectangle {
                        width: col.width - ok.width - 10 * raiz.e; height: 58 * raiz.e; radius: 9 * raiz.e
                        color: Qt.rgba(16/255, 16/255, 26/255, 0.5)
                        border.color: "#9dbcff"; border.width: clave.activeFocus ? Math.max(1, 2 * raiz.e) : 0
                        TextInput {
                            id: clave
                            anchors { fill: parent; leftMargin: 18 * raiz.e; rightMargin: 18 * raiz.e }
                            verticalAlignment: TextInput.AlignVCenter; clip: true
                            echoMode: TextInput.Password; passwordCharacter: "●"
                            color: "#d5dcfa"; selectionColor: "#c8adff"
                            font.family: raiz.letra; font.pixelSize: 17 * raiz.e; font.letterSpacing: 4 * raiz.e
                            activeFocusOnTab: true
                            onAccepted: raiz.entrar()
                            onTextEdited: if (raiz.estado === "error") raiz.estado = "vacio"
                        }
                        Text { anchors { left: parent.left; leftMargin: 18 * raiz.e; verticalCenter: parent.verticalCenter }
                               visible: clave.text === ""; text: raiz.estado === "error" ? "Escríbela otra vez" : "Escribe tu contraseña"
                               color: "#cdd4f2"; font.family: raiz.letra; font.pixelSize: 17 * raiz.e }
                    }
                    Rectangle {
                        id: ok
                        width: okT.width + 44 * raiz.e; height: 58 * raiz.e; radius: 9 * raiz.e; color: "#c8adff"
                        activeFocusOnTab: true
                        border.color: "#d5dcfa"; border.width: activeFocus ? 2 : 0
                        Keys.onReturnPressed: raiz.entrar()
                        Text { id: okT; anchors.centerIn: parent; text: "Entrar"; color: "#16161e"; font.family: raiz.letra; font.pixelSize: 17 * raiz.e; font.bold: true }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: raiz.entrar() }
                    }
                }
                Item { width: 1; height: 14 * raiz.e }
                Text {
                    height: 26 * raiz.e; font.family: raiz.letra; font.pixelSize: 16 * raiz.e; font.bold: true
                    text: raiz.estado === "error" ? "Contraseña incorrecta"
                        : raiz.estado === "entrando" ? "Abriendo " + (raiz.nombres[raiz.sesion] || "") + "…"
                        : keyboard.capsLock ? "Bloq Mayús está activado" : ""
                    color: raiz.estado === "error" ? "#ff9db0" : raiz.estado === "entrando" ? "#9dbcff" : "#e0af68"
                }
            }
        }

        Cristal {
            id: menu
            visible: config.demo === "menu"
            detras: fondo; tinte: 0.85; radio: 13 * raiz.e; linea: "#c8adff"; grosor: Math.max(1, 2 * raiz.e)
            x: 12 * raiz.e; y: 70 * raiz.e; width: 320 * raiz.e; height: lista.height + 16 * raiz.e
            Column {
                id: lista
                x: 8 * raiz.e; y: 8 * raiz.e; width: parent.width - 16 * raiz.e
                Repeater {
                    model: raiz.nombres
                    Rectangle {
                        width: lista.width; height: 48 * raiz.e; radius: 8 * raiz.e
                        color: index === raiz.sesion ? "#c8adff" : z.containsMouse ? "#3b4261" : "transparent"
                        Text { x: 16 * raiz.e; width: parent.width - 32 * raiz.e; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter
                               text: modelData; color: index === raiz.sesion ? "#16161e" : "#d5dcfa"; font.family: raiz.letra; font.pixelSize: 16 * raiz.e; font.bold: true }
                        MouseArea { id: z; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { raiz.sesion = index; menu.visible = false; clave.forceActiveFocus() } }
                    }
                }
            }
        }
    }
}

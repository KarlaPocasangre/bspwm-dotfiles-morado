import QtQuick 2.15
Marco {
    id: r
    // Lo pone panel.py: todas las apps, ya ordenadas por uso
    property var apps: []; readonly property bool enlinea: est.d.red !== ""
    property string g: "Todo"; property var filas: []; property var app: null
    property alias q: caja.text
    readonly property var grupos: [["Todo", "󰕰"], ["Internet", "󰖟"], ["Código", "󰅴"], ["Oficina", "󰈙"], ["Multimedia", "󰝚"], ["Juegos", "󰊴"], ["Sistema", "󰒓"]]
    signal abrir(string ident, bool otra)
    signal boton(string a)
    width: 1080 * s; height: 680 * s
    color: Qt.rgba(24/255, 22/255, 38/255, 0.78)

    function limpio(t) { return t.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "") }
    function empezar() { g = "Todo"; caja.text = ""; hacer(true); lista.positionViewAtBeginning(); caja.forceActiveFocus() }
    function hacer(inicio) {
        var t = limpio(caja.text.trim()), antes = app ? app.id : "", f = [], i
        var l = apps.filter(function (a) { return g === "Todo" || a.cat === g })
        function poner(x, titulo) { if (x.length) { f.push({ cab: titulo + " — " + x.length }); x.forEach(function (a) { f.push(a) }) } }
        if (t) {
            // primero lo que empieza así, luego lo que lo lleva en el nombre y al final lo que lo menciona
            var n = [[], [], []]
            l.forEach(function (a) { var x = limpio(a.nombre), p = x.indexOf(t)
                if (p === 0 || x.indexOf(" " + t) >= 0) n[0].push(a); else if (p > 0) n[1].push(a); else if (limpio(" " + a.desc + " " + a.claves).indexOf(" " + t) >= 0) n[2].push(a) })
            poner(n[0].concat(n[1], n[2]), "Resultados")
        } else { poner(l.filter(function (a) { return a.usada }), "Más usadas"); poner(l.filter(function (a) { return !a.usada }), "Las demás") }
        filas = f
        var s1 = f.length ? 1 : -1
        if (!inicio) for (i = 0; i < f.length; i++) if (f[i].id && f[i].id === antes) s1 = i
        elegir(s1)
    }
    function elegir(i) { lista.currentIndex = i; app = i >= 0 ? filas[i] : null }
    function mover(n) {
        var l = filas.length, i = lista.currentIndex; if (!app) return
        do { i = (i + n + l) % l } while (filas[i].cab)
        elegir(i); i === 1 ? lista.positionViewAtBeginning() : lista.positionViewAtIndex(i, ListView.Contain)
    }
    function saltar(n) { for (var i = 0; i < 6; i++) { var j = lista.currentIndex; if ((n > 0 && j >= filas.length - 1) || (n < 0 && j <= 1)) return; mover(n) } }
    function grupo(n) { var i = 0; grupos.forEach(function (x, k) { if (x[0] === g) i = k }); g = grupos[(i + n + 7) % 7][0]; hacer(true); lista.positionViewAtBeginning() }

    // --- Grupos
    Lado { width: 80 * s; height: parent.height; r: [16, 0, 0, 16] }
    Column { y: 16 * s; spacing: 10 * s
        Repeater { model: r.grupos
            Item { width: 80 * s; height: 50 * s
                readonly property bool on: r.g === modelData[0]
                Rectangle { width: 4 * s; height: parent.on ? 40 * s : mg.containsMouse ? 18 * s : 0; anchors.verticalCenter: parent.verticalCenter; radius: 2 * s; color: "#c8adff"
                    Behavior on height { NumberAnimation { duration: 130 } } }
                Rectangle { width: 50 * s; height: 50 * s; anchors.centerIn: parent; radius: parent.on || mg.containsMouse ? 16 * s : 25 * s
                    color: parent.on ? "#c8adff" : Qt.rgba(200/255, 173/255, 1, mg.containsMouse ? 0.24 : 0.14)
                    Behavior on radius { NumberAnimation { duration: 130 } }
                    Texto { anchors.centerIn: parent; t: 25; color: parent.parent.on ? "#16161e" : "#d5dcfa"; text: modelData[1] }
                    MouseArea { id: mg; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { r.g = modelData[0]; r.hacer(true); lista.positionViewAtBeginning() } } } } } }

    // --- Lista
    Item { id: medio; x: 80 * s; width: 670 * s; height: parent.height
        Row { x: 22 * s; height: 64 * s; spacing: 10 * s
            Texto { anchors.verticalCenter: parent.verticalCenter; t: 26; color: "#c8adff"; text: "#" }
            Texto { anchors.verticalCenter: parent.verticalCenter; t: 18; font.bold: true; text: r.g === "Todo" ? "todas-las-apps" : r.g.toLowerCase() } }
        Rectangle { anchors.right: parent.right; anchors.rightMargin: 16 * s; y: 11 * s; width: 354 * s; height: 42 * s; radius: 8 * s; color: Qt.rgba(16/255, 16/255, 26/255, 0.55)
            Texto { x: 12 * s; anchors.verticalCenter: parent.verticalCenter; t: 19; color: "#c3cbec"; text: "󰍉" }
            TextInput { id: caja; x: 42 * s; width: parent.width - 54 * s; anchors.verticalCenter: parent.verticalCenter; focus: true; clip: true
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16 * s; color: "#d5dcfa"; selectionColor: "#c8adff"; selectedTextColor: "#16161e"
                onTextEdited: { r.hacer(true); lista.positionViewAtBeginning() }
                Keys.onPressed: {
                    var k = event.key; event.accepted = true
                    if (k === Qt.Key_Down) r.mover(1); else if (k === Qt.Key_Up) r.mover(-1)
                    else if (k === Qt.Key_PageDown) r.saltar(1); else if (k === Qt.Key_PageUp) r.saltar(-1)
                    else if (k === Qt.Key_Backtab) r.grupo(-1); else if (k === Qt.Key_Tab) r.grupo(1)
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter) { if (r.app) r.abrir(r.app.id, !!(event.modifiers & Qt.ShiftModifier)) }
                    else if (k === Qt.Key_Escape) r.boton("cerrar")
                    else event.accepted = false
                } }
            Texto { visible: !caja.text; x: 44 * s; anchors.verticalCenter: parent.verticalCenter; t: 16; color: "#c3cbec"; text: "¿Qué quieres abrir?" } }
        Rectangle { y: 64 * s; width: parent.width; height: 1; color: Qt.rgba(200/255, 173/255, 1, 0.16) }
        ListView {
            id: lista; x: 14 * s; y: 65 * s; width: parent.width - 24 * s; height: parent.height - 66 * s; clip: true; model: r.filas
            boundsBehavior: Flickable.StopAtBounds; topMargin: 8 * s; bottomMargin: 12 * s; highlightFollowsCurrentItem: false; currentIndex: -1
            delegate: Item {
                width: lista.width; height: (modelData.cab ? 40 : 56) * s
                Texto { visible: !!modelData.cab; x: 8 * s; y: 14 * s; t: 13; font.bold: true; color: "#c3cbec"; text: modelData.cab || "" }
                Rectangle { visible: !modelData.cab; anchors.fill: parent; radius: 8 * s
                    readonly property bool on: lista.currentIndex === index
                    color: on ? Qt.rgba(200/255, 173/255, 1, 0.22) : mf.containsMouse ? Qt.rgba(200/255, 173/255, 1, 0.08) : "transparent"
                    Rectangle { x: 12 * s; anchors.verticalCenter: parent.verticalCenter; width: 40 * s; height: width; radius: width / 2; color: Qt.rgba(16/255, 16/255, 26/255, 0.6)
                        Image { anchors.centerIn: parent; width: 26 * s; height: width; sourceSize: Qt.size(52, 52); smooth: true; mipmap: true; asynchronous: true; source: modelData.cab ? "" : "image://icono/" + encodeURIComponent(modelData.icono) }
                        Rectangle { visible: !!modelData.abierta; x: 26 * s; y: 26 * s; width: 17 * s; height: width; radius: width / 2; color: "#1f1d30"
                            Rectangle { anchors.centerIn: parent; width: 11 * s; height: width; radius: width / 2; color: "#9ece6a" } } }
                    Column { x: 66 * s; anchors.verticalCenter: parent.verticalCenter; spacing: 1 * s; width: parent.width - x - at.width - 24 * s
                        Texto { width: parent.width; elide: Text.ElideRight; t: 15; font.bold: true; text: modelData.nombre || "" }
                        Texto { width: parent.width; elide: Text.ElideRight; visible: text; t: 13; color: "#c3cbec"; text: modelData.desc || "" } }
                    Texto { id: at; anchors.right: parent.right; anchors.rightMargin: 12 * s; anchors.verticalCenter: parent.verticalCenter; t: 13; color: "#c3cbec"; text: modelData.atajo || "" }
                    // Un clic abre, como siempre; pasar por encima enseña la ficha
                    MouseArea { id: mf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onPositionChanged: if (!parent.on) r.elegir(index)
                        onClicked: r.abrir(modelData.id, false) } } } }
        Rectangle { visible: lista.visibleArea.heightRatio < 1; anchors.right: parent.right; anchors.rightMargin: 4 * s; width: 4 * s; radius: 2 * s; color: "#c8adff"; opacity: 0.6
            y: lista.y + 6 * s + lista.visibleArea.yPosition * (lista.height - 12 * s); height: lista.visibleArea.heightRatio * (lista.height - 12 * s) }
        Texto { visible: !r.filas.length; anchors.horizontalCenter: parent.horizontalCenter; y: 140 * s; t: 16; text: "No hay ninguna app con ese nombre" } }

    // --- Ficha
    Lado { x: 750 * s; width: 330 * s; height: parent.height; r: [0, 16, 16, 0]; tinta: Qt.rgba(16/255, 16/255, 26/255, 0.42) }
    Item { x: 750 * s; width: 330 * s; height: parent.height
        Image { x: 0; y: 1; width: parent.width - 1; height: 116 * s; source: "cabecera.png"; smooth: true; mipmap: true }
        Item { visible: !!r.app; anchors.fill: parent
            readonly property var a: r.app || ({}); id: fi
            Rectangle { x: 20 * s; y: 66 * s; width: 104 * s; height: width; radius: width / 2; color: "#191826"
                Rectangle { anchors.centerIn: parent; width: 92 * s; height: width; radius: width / 2; color: "#211f33" }
                Image { anchors.centerIn: parent; width: 58 * s; height: width; sourceSize: Qt.size(116, 116); smooth: true; mipmap: true; source: r.app ? "image://icono/" + encodeURIComponent(fi.a.icono) : "" }
                Rectangle { x: 68 * s; y: 68 * s; width: 30 * s; height: width; radius: width / 2; color: "#191826"
                    Rectangle { anchors.centerIn: parent; width: 18 * s; height: width; radius: width / 2; color: fi.a.abierta ? "#9ece6a" : "#8a86ad" } } }
            Column { x: 20 * s; y: 182 * s; width: 290 * s; spacing: 3 * s
                Texto { width: parent.width; height: 27 * s; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; t: 20; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 14 * s; font.bold: true; text: fi.a.nombre || "" }
                Texto { width: parent.width; elide: Text.ElideRight; t: 15; text: fi.a.desc || " " } }
            Rectangle { x: 16 * s; y: 248 * s; width: 298 * s; height: 118 * s; radius: 10 * s; color: Qt.rgba(200/255, 173/255, 1, 0.09)
                Column { x: 14 * s; y: 11 * s; width: parent.width - 28 * s
                    Repeater { model: [["Grupo", fi.a.cat || ""], ["Estado", fi.a.abierta ? (fi.a.oculta ? "Oculta en el " : "En el escritorio ") + fi.a.abierta : "Cerrada"], ["Atajo", fi.a.atajo || "Sin atajo"]]
                        Item { width: parent.width; height: 32 * s
                            Texto { anchors.verticalCenter: parent.verticalCenter; color: "#c3cbec"; text: modelData[0] }
                            Rectangle { visible: index === 0; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: v.width + 37 * s; height: 26 * s; radius: 6 * s; color: Qt.rgba(200/255, 173/255, 1, 0.14)
                                Rectangle { x: 10 * s; anchors.verticalCenter: parent.verticalCenter; width: 10 * s; height: width; radius: width / 2; color: "#9dbcff" } }
                            Texto { id: v; anchors.right: parent.right; anchors.rightMargin: index ? 0 : 10 * s; anchors.verticalCenter: parent.verticalCenter; text: modelData[1] } } } } }
            Rectangle { x: 16 * s; y: 382 * s; width: 298 * s; height: 44 * s; radius: 8 * s; color: ma.containsMouse ? "#d6c2ff" : "#c8adff"
                Texto { anchors.centerIn: parent; t: 15; font.bold: true; color: "#16161e"; text: fi.a.abierta ? "Ir a la ventana" : "Abrir" }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.abrir(fi.a.id, false) } }
            Rectangle { visible: !!fi.a.abierta; x: 16 * s; y: 436 * s; width: 298 * s; height: 44 * s; radius: 8 * s; color: Qt.rgba(200/255, 173/255, 1, mo.containsMouse ? 0.24 : 0.14)
                Texto { anchors.centerIn: parent; text: "Abrir otra   Shift + Enter" }
                MouseArea { id: mo; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.abrir(fi.a.id, true) } } }
        Lado { y: parent.height - height; width: parent.width; height: 64 * s; r: [0, 0, 16, 0] }
        Item { y: parent.height - 64 * s; width: parent.width; height: 64 * s
            Caratula { x: 14 * s; anchors.verticalCenter: parent.verticalCenter; width: 38 * s; height: 38 * s; radio: 19 * s; foto: est.d.perfil; nota: false }
            Rectangle { x: 39 * s; y: 38 * s; width: 16 * s; height: width; radius: width / 2; color: "#191826"
                Rectangle { anchors.centerIn: parent; width: 10 * s; height: width; radius: width / 2; color: r.enlinea ? "#9ece6a" : "#8a86ad" } }
            Column { x: 62 * s; anchors.verticalCenter: parent.verticalCenter
                Texto { t: 15; font.bold: true; text: est.d.usuario }
                Texto { t: 13; color: "#c3cbec"; text: r.enlinea ? "En línea" : "Sin conexión" } }
            Row { anchors.right: parent.right; anchors.rightMargin: 10 * s; anchors.verticalCenter: parent.verticalCenter; spacing: 4 * s
                Repeater { model: [["config", "󰒓"], ["bloquear", "󰌾"], ["apagar", "󰐥"]]
                    Boton { width: 38 * s; base: "transparent"; icono: modelData[1]; onPulsado: r.boton(modelData[0]) } } } } }
}

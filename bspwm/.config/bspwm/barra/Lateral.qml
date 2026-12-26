import QtQuick 2.15
Rectangle {
    id: caja; readonly property bool corta: s < 1; width: 60 * s; height: 1004 * s; radius: 16 * s; color: Qt.rgba(24/255, 22/255, 38/255, 0.78)
    Column {
        id: arriba; y: 8 * s; anchors.horizontalCenter: parent.horizontalCenter; spacing: (caja.corta ? 8 : 10) * s
        Btn { width: 44 * s; height: 44 * s; lado: true; aviso: "Nota nueva"; onClic: b.accion("nota")
            Trazo { anchors.centerIn: parent; t: 22; c: "#c8adff"; p: "M4 20l4-1L19 8l-3-3L5 16z M14 7l3 3" } }
        Rectangle { width: 44 * s; height: dock.height + 6 * s; radius: 15 * s; color: Qt.rgba(16/255, 16/255, 26/255, 0.5)
            Column { id: dock; anchors.centerIn: parent; spacing: (caja.corta ? 2 : 5) * s
                Repeater { model: d.dock
                    Btn { width: 38 * s; height: 38 * s; curva: 12; lado: true
                        aviso: modelData.nombre + (modelData.v.length > 1 ? "  ·  " + modelData.v.length + " ventanas" : modelData.v.length ? "" : "  ·  cerrado")
                            + (modelData.oculta ? "  ·  " + (modelData.oculta > 1 ? modelData.oculta + " ocultas" : modelData.v.length > 1 ? "1 oculta" : "oculta") : "")
                        onClic: b.app(modelData.id, false); onMedio: b.app(modelData.id, true)
                        Rectangle { anchors.fill: parent; radius: 12 * s; color: "#c8adff"; visible: modelData.on }
                        // El icono siempre en el centro; el puntito va aparte y no lo mueve
                        Image { width: 22 * s; height: 22 * s; sourceSize: Qt.size(44, 44); smooth: true; mipmap: true; anchors.centerIn: parent
                            source: "image://icono/" + encodeURIComponent(modelData.icono) }
                        Rectangle { visible: !modelData.on && modelData.v.length > 0; width: 5 * s; height: 5 * s; radius: 2.5 * s; anchors.horizontalCenter: parent.horizontalCenter; y: 33 * s
                            color: modelData.oculta == modelData.v.length ? "transparent" : "#c8adff"; border.color: "#c8adff" } } } } }
    }
    Btn {
        visible: d.grados != ""; width: 56 * s; height: (caja.corta ? 30 : 92) * s; lado: true; aviso: "Clima  ·  abrir el tablero"; onClic: b.accion("tablero")
        anchors.horizontalCenter: parent.horizontalCenter; y: arriba.y + arriba.height + (abajo.y - arriba.y - arriba.height - height) / 2
        Column { anchors.centerIn: parent
            T { t: 26; height: 30 * s; visible: !caja.corta; text: d.icoCielo; color: "#7dcfff"; anchors.horizontalCenter: parent.horizontalCenter }
            T { t: caja.corta ? 19 : 24; height: 28 * s; font.bold: true; text: d.grados.replace("°", ""); anchors.horizontalCenter: parent.horizontalCenter
                T { t: caja.corta ? 15 : 18; font.bold: true; text: "°"; anchors.left: parent.right; anchors.top: parent.top } }
            T { visible: !caja.corta; t: 13; width: 54 * s; height: 20 * s; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9; text: d.cielo; color: "#cdd4f2" } }
    }
    Column {
        id: abajo; anchors.bottom: parent.bottom; anchors.bottomMargin: 8 * s; anchors.horizontalCenter: parent.horizontalCenter; spacing: (caja.corta ? 3 : 6) * s
        Anillo { n: d.cpu; texto: "CPU"; c: "#ff9e64"; aviso: "Procesador: " + d.cpu + " %" }
        Anillo { n: d.ram; texto: "RAM"; c: "#c8adff"; aviso: "Memoria: " + d.ram + " %" }
        Item { width: 44 * s; height: 9 * s; Rectangle { width: 28 * s; height: 1; color: "#565f89"; anchors.centerIn: parent } }
        Icono { aviso: "Bitwarden"; onClic: b.accion("bitwarden")
            Image { anchors.centerIn: parent; width: 20 * s; height: 20 * s; sourceSize: Qt.size(40, 40); mipmap: true; source: "image://icono/com.bitwarden.desktop" } }
        Icono { p: "M12 3l8 4.5v9L12 21l-8-4.5v-9z M4 7.5l8 4.5l8-4.5 M12 12v9"; c: d.dockerVa ? "#7dcfff" : "#737aa2"; numero: d.docker
            aviso: d.dockerVa ? "Contenedores en marcha: " + d.docker : "Docker está apagado"; onClic: b.accion("docker") }
        Icono { p: "M12 19V5 M6 11l6-6l6 6"; c: "#9ece6a"; numero: d.nuevas; aviso: d.nuevas ? "Actualizaciones: " + d.nuevas : "Todo al día"; onClic: b.accion("nuevas") }
        Item { width: 44 * s; height: 9 * s; Rectangle { width: 28 * s; height: 1; color: "#565f89"; anchors.centerIn: parent } }
        Icono { p: "M4 8h3l2-3h6l2 3h3v11H4z M12 10a3.5 3.5 0 1 0 0 7a3.5 3.5 0 0 0 0-7"; c: "#9dbcff"; aviso: "Captura de pantalla"; onClic: b.accion("captura") }
        Icono { p: "M3 5h12v9H3z M9 14v4 M6 18h6 M17 9h4v9h-6"; c: "#7dcfff"; aviso: "Cambiar de pantallas"; onClic: b.accion("pantallas") }
        Icono { p: "M20 14.5A8.5 8.5 0 0 1 9.5 4a8.5 8.5 0 1 0 10.500 10.500z"; c: "#e0af68"; aviso: "Luz nocturna: " + (d.noche ? "encendida" : "apagada"); onClic: b.accion("noche")
            Rectangle { z: -1; anchors.fill: parent; radius: 11 * s; visible: d.noche; color: Qt.rgba(224/255, 175/255, 104/255, 0.25) } }
        Icono { p: "M12 3v9 M7 6.500a8 8 0 1 0 10 0"; c: "#ff9db0"; aviso: "Bloquear, suspender o apagar"; onClic: b.accion("apagar") }
    }
}

import QtQuick 2.15
Marco {
    id: r
    // Para añadir un atajo: [[teclas], "qué hace"]. «o» y «+» salen como texto suelto.
    readonly property var columnas: [
        [{ n: "Abrir", i: "󰀻", c: "#c8adff", f: [[["Super", "Espacio"], "Menú de aplicaciones"], [["Super", "T"], "Terminal"], [["Super", "B"], "Brave"], [["Super", "E"], "Archivos"],
                [["Super", "N"], "Nota nueva"], [["Super", "C"], "Claude"], [["Super", "Shift", "S"], "Spotify"], [["ImprPant"], "Captura de pantalla"]] },
         { n: "Ratón", i: "󰍽", c: "#e0af68", f: [[["Super", "arrastrar"], "Mover la ventana"], [["Super", "clic derecho"], "Cambiar el tamaño"]] }],
        [{ n: "Ventanas", i: "󱂬", c: "#9dbcff", f: [[["Super", "H", "J", "K", "L"], "Mover el foco"], [["Super", "Shift", "H J K L"], "Mover la ventana"], [["Super", "Alt", "H J K L"], "Tamaño"],
                [["Super", "F"], "Pantalla completa"], [["Super", "S"], "Flotar o mosaico"], [["Super", "W"], "Cerrar"], [["Super", "M"], "Ocultar sin cerrar"], [["Super", "Shift", "M"], "Recuperar la oculta"]] },
         { n: "Escritorio", i: "󰏘", c: "#9ece6a", f: [[["Super", "Shift", "B"], "Barra izquierda"], [["Super", "Shift", "V"], "Barras de música"]] }],
        [{ n: "Escritorios", i: "󰍹", c: "#7dcfff", f: [[["Super", "1-6"], "Ir a un escritorio"], [["Super", "Shift", "1-6"], "Enviar la ventana"], [["Super", "Tab"], "Volver al anterior"],
                [["Super", "O"], "Pasar a la otra pantalla"], [["Super", "P"], "Elegir pantallas"]] },
         { n: "Sesión", i: "󰐥", c: "#ff9db0", f: [[["Super", "X"], "Bloquear"], [["Super", "Shift", "E"], "Salir o apagar"], [["Super", "Shift", "R"], "Recargar todo"], [["Super", "F1"], "Ver esta hoja"]] }]]
    color: Qt.rgba(24/255, 22/255, 38/255, 0.72)
    width: 1290 * s; height: fila.height + 96 * s
    Texto { x: 24 * s; y: 22 * s; t: 24; font.bold: true; color: "#c8adff"; text: "Atajos de teclado" }
    Row { anchors.right: parent.right; anchors.rightMargin: 24 * s; y: 24 * s; spacing: 10 * s
        Tecla { letra: "Esc" } Texto { anchors.verticalCenter: parent.verticalCenter; color: "#cdd4f2"; text: "cerrar" } }
    Row { id: fila; x: 24 * s; y: 72 * s; spacing: 14 * s
        Repeater { model: r.columnas
            Column { spacing: 14 * s
                Repeater { model: modelData
                    Tarjeta {
                        id: g
                        readonly property var d: modelData
                        width: 404 * s; height: lista.height + 62 * s
                        Texto { x: 18 * s; y: 13 * s; t: 20; color: g.d.c; text: g.d.i }
                        Texto { x: 48 * s; y: 15 * s; t: 16; font.bold: true; color: g.d.c; text: g.d.n }
                        Column { id: lista; x: 18 * s; y: 48 * s; width: parent.width - 36 * s
                            Repeater { model: g.d.f
                                Item { width: lista.width; height: 37 * s
                                    Texto { anchors.verticalCenter: parent.verticalCenter; text: modelData[1] }
                                    Row { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 5 * s
                                        Repeater { model: modelData[0]; Tecla { letra: modelData } } } } } }
                    } } } } }
}

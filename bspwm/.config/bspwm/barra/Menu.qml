import QtQuick 2.15
Rectangle { width: Math.round(58 * s); height: Math.round(49 * s); radius: 16 * s; color: "#16161e"
    Btn { anchors.fill: parent; curva: 16; aviso: "Aplicaciones"; onClic: b.accion("menu") }
    Trazo { anchors.centerIn: parent; t: 24; c: "#c8adff"; p: "M5 5h5v5H5z M14 5h5v5h-5z M5 14h5v5H5z M14 14h5v5h-5z" } }

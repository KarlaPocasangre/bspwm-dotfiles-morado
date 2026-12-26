import QtQuick 2.15
// Icono centrado; el número, si no es cero, va en la esquina
Btn { property alias p: i.p; property alias c: i.c; property int numero: 0; width: 44 * s; height: 36 * s; lado: true
    Trazo { id: i; t: 20; visible: p != ""; anchors.centerIn: parent }
    Rectangle { visible: numero > 0; x: 25 * s; y: 3 * s; width: Math.max(height, n.width + 7 * s); height: 14 * s; radius: height / 2; color: i.c
        T { id: n; t: 10; font.bold: true; color: "#16161e"; text: numero > 99 ? "99" : numero; anchors.centerIn: parent } } }

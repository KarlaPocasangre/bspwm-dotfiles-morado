import QtQuick 2.15
Btn { property alias p: i.p; property alias c: i.c; property alias texto: t.text; property alias tinta: t.color
    width: f.width + 10 * s; height: 30 * s; anchors.verticalCenter: parent ? parent.verticalCenter : undefined; onClic: b.accion("ajustes")
    Row { id: f; anchors.centerIn: parent; spacing: 7 * s
        Trazo { id: i; anchors.verticalCenter: parent.verticalCenter }
        T { id: t; visible: text != "" } } }

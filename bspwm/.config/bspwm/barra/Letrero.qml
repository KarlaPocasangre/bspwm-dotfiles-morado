import QtQuick 2.15
Rectangle { property alias texto: t.text; width: t.width + 24; height: 32; radius: 8; color: "#f216161e"; border.color: "#565f89"
    T { id: t; t: 13; anchors.centerIn: parent } }

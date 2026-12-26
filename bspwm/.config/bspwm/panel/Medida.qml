import QtQuick 2.15
Item {
    property string nombre; property int valor; property color tono; property string signo: "%"
    height: 20 * s
    Texto { text: nombre; anchors.verticalCenter: parent.verticalCenter }
    Rectangle { x: 80 * s; width: parent.width - 132 * s; height: 8 * s; radius: 4 * s; color: "#292e42"; anchors.verticalCenter: parent.verticalCenter
        Rectangle { width: parent.width * Math.min(100, valor) / 100; height: parent.height; radius: parent.radius; color: tono; Behavior on width { NumberAnimation { duration: 300 } } } }
    Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: valor + signo }
}

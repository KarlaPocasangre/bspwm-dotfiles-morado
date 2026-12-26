import QtQuick 2.15
Item {
    id: d
    property string icono; property color tono; property int valor; property bool pulsable: false
    signal mueve(int n); signal toca
    height: 44 * s
    Texto { id: i; width: 24 * s; anchors.verticalCenter: parent.verticalCenter; text: d.icono; t: 22; color: d.tono
        MouseArea { anchors.fill: parent; anchors.margins: -8; enabled: d.pulsable; cursorShape: Qt.PointingHandCursor; onClicked: d.toca() } }
    Item {
        id: v
        anchors { left: i.right; leftMargin: 14 * s; right: n.left; rightMargin: 14 * s; top: parent.top; bottom: parent.bottom }
        Rectangle { width: parent.width; height: 10 * s; radius: 5 * s; color: "#292e42"; anchors.verticalCenter: parent.verticalCenter
            Rectangle { width: parent.width * d.valor / 100; height: parent.height; radius: parent.radius; color: d.tono } }
        Rectangle { width: 22 * s; height: 22 * s; radius: 7 * s; color: "#d5dcfa"; anchors.verticalCenter: parent.verticalCenter; x: (v.width - width) * d.valor / 100 }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor; preventStealing: true
            function ir(x) { d.mueve(Math.round(Math.max(0, Math.min(1, (x - 11 * s) / (width - 22 * s))) * 100)) }
            onPressed: ir(mouse.x); onPositionChanged: if (pressed) ir(mouse.x)
            onWheel: d.mueve(d.valor + (wheel.angleDelta.y > 0 ? 5 : -5))
        }
    }
    Texto { id: n; width: 42 * s; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: d.valor + "%" }
}

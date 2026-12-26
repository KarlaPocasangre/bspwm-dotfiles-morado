import QtQuick 2.15
Rectangle {
    id: caja
    property var ws: d.mon[monitor] || d.mon[Object.keys(d.mon)[0]] || []
    width: Math.round((62 + 22 + Math.max(1, ws.length) * 20) * s); height: Math.round(42 * s); radius: 21 * s; color: Qt.rgba(24/255, 22/255, 38/255, 0.78)
    Row {
        anchors.centerIn: parent
        Repeater {
            model: caja.ws.length
            Btn {
                property var w: caja.ws[index] || {}
                width: (w.aqui ? 42 : 20) * s; height: 34 * s; luz: "transparent"; aviso: w.n || ""
                onClic: b.ir(w.n)
                onRueda: b.ir(n > 0 ? "prev.local" : "next.local")
                Rectangle { anchors.centerIn: parent; width: parent.width - 10 * s; height: 10 * s; radius: 5 * s
                    color: parent.w.aqui ? "#c8adff" : parent.w.urge ? "#f7768e" : parent.encima ? "#ffffff" : parent.w.lleno ? "#d5dcfa" : "#737aa2"
                    Behavior on width { NumberAnimation { duration: 180 } } }
            }
        }
    }
}

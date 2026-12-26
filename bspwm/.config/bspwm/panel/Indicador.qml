import QtQuick 2.15
Marco {
    id: r
    property var e: est.d
    readonly property bool v: e.tipo === "vol"
    readonly property int n: v ? (e.mudo ? 0 : e.vol) : e.bri
    linea: v ? "#9dbcff" : "#e0af68"; width: 380 * s; height: 68 * s
    Texto { x: 20 * s; anchors.verticalCenter: parent.verticalCenter; t: 26; color: r.linea; text: r.v ? (r.e.mudo ? "󰝟" : "󰕾") : "󰃠" }
    Rectangle { x: 64 * s; width: parent.width - 64 * s - 92 * s; height: 10 * s; radius: 5 * s; color: "#292e42"; anchors.verticalCenter: parent.verticalCenter
        Rectangle { width: parent.width * Math.min(100, r.n) / 100; height: parent.height; radius: parent.radius; color: r.linea; Behavior on width { NumberAnimation { duration: 90 } } } }
    Texto { anchors.right: parent.right; anchors.rightMargin: 22 * s; anchors.verticalCenter: parent.verticalCenter; t: 17; font.bold: true; text: r.v && r.e.mudo ? "Mudo" : r.n + "%" }
}

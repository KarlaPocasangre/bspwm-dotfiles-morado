import QtQuick 2.15
import QtGraphicalEffects 1.15
Item {
    id: k
    property string foto; property real radio: 12 * s; property bool nota: true
    Rectangle { anchors.fill: parent; radius: k.radio; visible: k.nota && f.status !== Image.Ready
        gradient: Gradient { GradientStop { position: 0; color: "#c8adff" } GradientStop { position: 1; color: "#5b4aa8" } }
        Texto { anchors.centerIn: parent; text: "󰝚"; t: k.width / s * 0.4; color: "#16161e" } }
    Image { id: f; anchors.fill: parent; source: k.foto; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(420, 420); mipmap: true; visible: false }
    Rectangle { id: m; anchors.fill: parent; radius: k.radio; visible: false }
    OpacityMask { anchors.fill: parent; source: f; maskSource: m; visible: f.status === Image.Ready }
}

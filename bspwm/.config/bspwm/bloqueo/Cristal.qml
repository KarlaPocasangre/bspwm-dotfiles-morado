import QtQuick 2.15
import QtGraphicalEffects 1.15

// Panel de cristal: difumina lo que tiene detrás y lo tiñe.
Item {
    id: panel
    property Item detras
    property real tinte: 0.62
    property real radio: 13
    property color linea: "transparent"
    property int grosor: 0

    ShaderEffectSource {
        id: trozo
        anchors.fill: parent
        sourceItem: panel.detras
        sourceRect: Qt.rect(panel.x, panel.y, panel.width, panel.height)
        visible: false
    }
    FastBlur { id: borroso; anchors.fill: parent; source: trozo; radius: 64; visible: false }
    Rectangle { id: forma; anchors.fill: parent; radius: panel.radio; visible: false }
    OpacityMask { anchors.fill: parent; source: borroso; maskSource: forma }
    Rectangle {
        anchors.fill: parent
        radius: panel.radio
        color: Qt.rgba(24/255, 22/255, 38/255, panel.tinte)
        border.color: panel.linea
        border.width: panel.grosor
    }
}

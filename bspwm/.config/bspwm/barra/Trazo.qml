import QtQuick 2.15
Image {
    property string p; property string c: "#d5dcfa"; property real t: 18
    width: Math.round(t * s); height: width; sourceSize: Qt.size(width, height)
    source: "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="' + p + '" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>')
}

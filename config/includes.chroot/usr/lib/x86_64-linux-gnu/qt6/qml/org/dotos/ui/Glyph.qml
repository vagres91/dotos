// One DotBase line icon, in any colour
import QtQuick
import "Icons.js" as I

Image {
    id: g
    property string name
    property color color: "#ecedf2"
    property real size: 20
    property real stroke: 2
    width: size
    height: size
    sourceSize: Qt.size(Math.ceil(size * 2), Math.ceil(size * 2))
    smooth: true
    mipmap: true
    function hex(c) {
        const h = v => ("0" + Math.round(v * 255).toString(16)).slice(-2);
        return "#" + h(c.r) + h(c.g) + h(c.b);
    }
    source: {
        const body = I.ICONS[name];
        if (!body)
            return "";
        const c = hex(color);
        const svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="48" height="48" fill="none" stroke="' + c
            + '" stroke-width="' + stroke + '" stroke-linecap="round" stroke-linejoin="round">' + body.replace(/currentColor/g, c) + '</svg>';
        return "data:image/svg+xml;utf8," + encodeURIComponent(svg);
    }
}

// A line icon by name, from DotBase's set or the few extra ones in More.js
import QtQuick
import "../ui/Icons.js" as I
import "More.js" as M

Image {
    id: g
    property string name
    property color color: Pal.ink
    property real size: 18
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
        const body = I.ICONS[name] || M.ICONS[name];
        if (!body) return "";
        const c = hex(color);
        const svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="48" height="48" fill="none" stroke="' + c
            + '" stroke-opacity="' + color.a + '" stroke-width="' + stroke + '" stroke-linecap="round" stroke-linejoin="round">' + body.replace(/currentColor/g, c) + '</svg>';
        return "data:image/svg+xml;utf8," + encodeURIComponent(svg);
    }
}

// What a file looks like in Files: a folder drawn in colour, a picture's own preview, or a coloured page with an icon
import QtQuick
import org.dotos.kit

Item {
    id: t
    property var entry
    property real size: 64
    width: size
    height: size * 0.84
    readonly property var colors: ({ doc: "#2f93d6", txt: "#8a8fa0", sheet: "#1fbf8f", pdf: "#e5242f", song: "#ff5b37", file: "#8a8fa0",
                                     code: "#5d67ee", zip: "#f2b01e", video: "#8b4af0", app: "#e2449a" })
    readonly property var folderColors: ({ Documents: "#2f93d6", Downloads: "#1fbf8f", Music: "#ff5b37", Pictures: "#19c0e6", Videos: "#8b4af0", Desktop: "#5d67ee" })
    function hex(c) { const h = v => ("0" + Math.round(v * 255).toString(16)).slice(-2); return "#" + h(c.r) + h(c.g) + h(c.b); }
    function folderSvg(c) {
        const dark = hex(Pal.mix(c, Pal.night, 0.72));
        return "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 40" width="192" height="160">'
            + '<path d="M3 6a4 4 0 0 1 4-4h11l5 5h18a4 4 0 0 1 4 4v23a4 4 0 0 1-4 4H7a4 4 0 0 1-4-4z" fill="' + dark + '"/>'
            + '<path d="M3 14h42v20a4 4 0 0 1-4 4H7a4 4 0 0 1-4-4z" fill="' + hex(c) + '"/><path d="M3 14h42v1.5H3z" fill="#fff" opacity=".35"/></svg>');
    }
    readonly property bool isDir: !!entry && entry.dir
    readonly property bool isPic: !!entry && entry.kind === "pic"
    readonly property color c: !entry ? "#8a8fa0" : isDir ? (folderColors[entry.name] || "#2f93d6") : (colors[entry.kind] || "#8a8fa0")

    Image {
        visible: t.isDir
        anchors.fill: parent
        anchors.margins: parent.width * 0.06
        fillMode: Image.PreserveAspectFit
        source: t.isDir ? t.folderSvg(t.c) : ""
        sourceSize: Qt.size(192, 160)
        smooth: true
    }
    Rectangle {
        visible: t.isPic && pic.status === Image.Ready
        anchors.centerIn: parent
        width: Math.min(parent.width, pic.paintedWidth + 2)
        height: Math.min(parent.height, pic.paintedHeight + 2)
        radius: 6
        color: "transparent"
        border.color: Pal.seam2
        clip: true
        Image {
            id: pic
            anchors.centerIn: parent
            width: t.width; height: t.height
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: true
            sourceSize: Qt.size(256, 256)
            source: t.isPic ? "file://" + encodeURI(t.entry.path).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""
        }
    }
    Rectangle {
        visible: !t.isDir && !(t.isPic && pic.status === Image.Ready)
        anchors.centerIn: parent
        height: parent.height
        width: height * 0.8
        radius: 7
        color: Pal.mix(t.c, Pal.hull2, 0.2)
        border.color: Pal.tint(t.c, 0.45)
        Ico { anchors.centerIn: parent; name: t.entry && t.entry.icon ? t.entry.icon : "file"; size: parent.width * 0.45; color: t.c }
    }
}

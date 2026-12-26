// A thin scroll bar for any Flickable
import QtQuick

Rectangle {
    id: bar
    property Flickable flick
    visible: flick && flick.contentHeight > flick.height + 1
    anchors.right: flick ? flick.right : undefined
    anchors.rightMargin: 2
    width: 6
    radius: 3
    color: Pal.seam3
    opacity: hover.containsMouse || (flick && flick.moving) ? 1 : 0.6
    y: flick ? flick.y + flick.visibleArea.yPosition * flick.height : 0
    height: flick ? Math.max(30, flick.visibleArea.heightRatio * flick.height) : 0
    MouseArea {
        id: hover
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        drag.target: null
        property real start: 0
        property real startY: 0
        onPressed: (m) => { start = mapToItem(bar.parent, m.x, m.y).y; startY = bar.flick.contentY; }
        onPositionChanged: (m) => {
            if (!pressed) return;
            const dy = mapToItem(bar.parent, m.x, m.y).y - start;
            const f = bar.flick;
            f.contentY = Math.max(0, Math.min(f.contentHeight - f.height, startY + dy / f.height * f.contentHeight));
        }
    }
}

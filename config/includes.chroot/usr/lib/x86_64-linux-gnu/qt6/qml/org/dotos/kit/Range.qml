// A slider like input[type=range] in the preview, with the value shown next to it
import QtQuick

Item {
    id: r
    property real from: 0
    property real to: 100
    property real value: 50
    property color c: Pal.ink
    property string unit: "%"
    property bool showValue: true
    signal moved(real value)
    implicitWidth: 280
    implicitHeight: 26
    readonly property real frac: (value - from) / (to - from)
    Item {
        id: track
        anchors.left: parent.left
        anchors.right: out.left
        anchors.rightMargin: r.showValue ? 12 : 0
        height: parent.height
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: Pal.seam3 }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * r.frac; height: 6; radius: 3; color: r.c }
        Rectangle { x: parent.width * r.frac - 8; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; radius: 8; color: r.c }
        MouseArea {
            anchors.fill: parent
            function set(mx) { r.value = Math.round(r.from + Math.max(0, Math.min(1, mx / width)) * (r.to - r.from)); r.moved(r.value); }
            onPressed: (m) => set(m.x)
            onPositionChanged: (m) => { if (pressed) set(m.x); }
            onWheel: (w) => { r.value = Math.max(r.from, Math.min(r.to, r.value + (w.angleDelta.y > 0 ? 5 : -5))); r.moved(r.value); }
        }
    }
    Text {
        id: out
        visible: r.showValue
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: r.showValue ? 44 : 0
        horizontalAlignment: Text.AlignRight
        text: Math.round(r.value) + r.unit
        font.family: Pal.font; font.pixelSize: 14
        color: Pal.haze
    }
}

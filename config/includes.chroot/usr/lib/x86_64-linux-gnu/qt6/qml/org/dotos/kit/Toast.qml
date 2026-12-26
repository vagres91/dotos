// A short message at the bottom of a window
import QtQuick

Rectangle {
    id: t
    property string text
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: shown ? 40 : 20
    property bool shown: false
    opacity: shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 180 } }
    Behavior on anchors.bottomMargin { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    width: Math.min(parent.width - 40, msg.implicitWidth + 36)
    height: 42
    radius: 21
    color: Pal.hull3
    border.color: Pal.seam3
    z: 1000
    Text { id: msg; anchors.centerIn: parent; width: Math.min(implicitWidth, t.width - 36); elide: Text.ElideRight; text: t.text; color: Pal.ink; font.family: Pal.font; font.pixelSize: 14 }
    Timer { id: hide; interval: 2600; onTriggered: t.shown = false }
    function show(s) { text = s; shown = true; hide.restart(); }
}

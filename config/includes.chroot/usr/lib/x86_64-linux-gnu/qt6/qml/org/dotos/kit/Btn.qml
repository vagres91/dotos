// A toolbar button: an icon, maybe a label, round corners, a soft background on hover or when on
import QtQuick

Rectangle {
    id: b
    property string icon
    property string text
    property bool on: false
    property bool enabled_: true
    property real iconSize: 18
    property color iconColor: Pal.ink
    property string tip
    signal clicked()
    signal pressedAt(real x, real y)
    implicitWidth: Math.max(36, row.implicitWidth + 16)
    implicitHeight: 36
    radius: 9
    opacity: enabled_ ? 1 : 0.3
    color: on || ma.containsMouse ? Pal.seam2 : "transparent"
    scale: ma.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 100 } }
    Behavior on color { ColorAnimation { duration: 120 } }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Ico { name: b.icon; size: b.iconSize; color: b.iconColor; anchors.verticalCenter: parent.verticalCenter; visible: b.icon !== "" }
        Text { text: b.text; visible: b.text !== ""; color: Pal.ink; font.family: Pal.font; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        enabled: b.enabled_
        onClicked: b.clicked()
    }
}

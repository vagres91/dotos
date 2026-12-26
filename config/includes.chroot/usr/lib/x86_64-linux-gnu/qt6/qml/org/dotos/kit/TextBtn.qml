// The .btn of the preview: a filled pill with text, the main one in the app colour
import QtQuick

Rectangle {
    id: b
    property string text
    property string icon
    property bool main: false
    property color c: Pal.ink
    property color on: Pal.night
    property bool enabled_: true
    signal clicked()
    implicitWidth: row.implicitWidth + 30
    implicitHeight: 38
    radius: 10
    opacity: enabled_ ? 1 : 0.6
    color: main ? (ma.containsMouse ? Qt.lighter(c, 1.1) : c) : (ma.containsMouse ? Pal.hull3 : Pal.hull2)
    border.color: main ? "transparent" : (ma.containsMouse ? Pal.seam3 : Pal.seam2)
    scale: ma.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 100 } }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Ico { name: b.icon; visible: b.icon !== ""; size: 17; color: b.main ? b.on : Pal.ink; anchors.verticalCenter: parent.verticalCenter }
        Text { text: b.text; color: b.main ? b.on : Pal.ink; font.family: Pal.font; font.pixelSize: 14; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; enabled: b.enabled_; onClicked: b.clicked() }
}

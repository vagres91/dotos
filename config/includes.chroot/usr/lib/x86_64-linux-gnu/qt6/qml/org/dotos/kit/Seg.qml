// A row of choices where one is picked (.seg in the preview). options: [[value, label], ...]
import QtQuick

Rectangle {
    id: g
    property var options: []
    property string value
    signal picked(string value)
    implicitWidth: row.implicitWidth + 8
    implicitHeight: 40
    radius: 12
    color: Pal.inside
    border.color: Pal.seam2
    Row {
        id: row
        x: 4; y: 4
        spacing: 2
        Repeater {
            model: g.options
            delegate: Rectangle {
                required property var modelData
                readonly property bool on: g.value === modelData[0]
                width: lab.implicitWidth + 28
                height: 32
                radius: 9
                color: on ? Pal.hull3 : (ma.containsMouse ? Pal.seam : "transparent")
                border.color: on && Pal.light ? Pal.seam2 : "transparent"
                Text { id: lab; anchors.centerIn: parent; text: modelData[1]; font.family: Pal.font; font.pixelSize: 14; font.weight: on ? Font.DemiBold : Font.Normal; color: on ? Pal.ink : Pal.haze }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: { g.value = modelData[0]; g.picked(modelData[0]); } }
            }
        }
    }
}

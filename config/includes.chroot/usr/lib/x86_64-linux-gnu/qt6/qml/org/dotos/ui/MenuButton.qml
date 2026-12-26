// A button in the top bar (#mbar button in os.css): 28 px high, rounded, light hover
import QtQuick

Rectangle {
    id: b
    property string text
    property bool bold: false
    property bool on: false
    property alias hovered: m.containsMouse
    default property alias content: inner.data
    signal clicked()
    signal wheel(var wheel)
    readonly property bool hasContent: inner.childrenRect.width > 0
    implicitWidth: row.implicitWidth + 20
    implicitHeight: 28
    radius: 7
    color: on || m.containsMouse ? Theme.seam2 : "transparent"
    Row {
        id: row
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 9
        Item { id: inner; visible: b.hasContent; width: childrenRect.width; height: childrenRect.height; anchors.verticalCenter: parent.verticalCenter }
        Text {
            id: label
            visible: b.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: b.text
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: b.bold ? Font.Bold : Font.Normal
            color: Theme.ink
        }
    }
    MouseArea {
        id: m
        anchors.fill: parent
        hoverEnabled: true
        onClicked: b.clicked()
        onWheel: (w) => b.wheel(w)
    }
}

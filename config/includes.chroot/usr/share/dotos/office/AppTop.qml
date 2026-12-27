// The top of every Dotos office app: its round badge and name, the file name, and a row of tools under it.
import QtQuick
import org.dotos.kit

Rectangle {
    id: t
    property string icon
    property string name
    property color c
    property string file: ""
    property bool dirty: false
    default property alias tools: row.data
    property alias actions: rightRow.data
    width: parent ? parent.width : 0
    height: 104
    color: "transparent"
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Pal.seam }
    Row {
        x: 16; y: 12
        spacing: 10
        Rectangle { width: 34; height: 34; radius: 17; color: Pal.tint(t.c, 0.17)
            Ico { anchors.centerIn: parent; name: t.icon; size: 17; color: t.c } }
        Text { anchors.verticalCenter: parent.verticalCenter; text: t.name; font.family: Pal.font; font.pixelSize: 18; font.weight: Font.Bold; color: Pal.ink }
        Text { anchors.verticalCenter: parent.verticalCenter; text: (t.dirty ? "● " : "") + (t.file || "Untitled"); leftPadding: 6
            font.family: Pal.font; font.pixelSize: 14; color: Pal.haze; elide: Text.ElideMiddle; width: Math.min(implicitWidth, t.width - 420) }
    }
    Row { id: rightRow; anchors.right: parent.right; anchors.rightMargin: 14; y: 11; spacing: 8 }
    Flickable {
        x: 10; y: 56
        width: parent.width - 20
        height: 40
        contentWidth: row.width
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Row { id: row; spacing: 2; height: 40 }
    }
}

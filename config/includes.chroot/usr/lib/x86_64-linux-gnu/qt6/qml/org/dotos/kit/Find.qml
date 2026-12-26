// A search field (.find): icon, text, the app colour on the border while typing
import QtQuick

Rectangle {
    id: f
    property alias text: input.text
    property alias input: input
    property string placeholder: "Search"
    property string icon: "search"
    property color c: Pal.ink
    property real fontSize: 15
    signal accepted()
    signal escaped()
    implicitHeight: 40
    radius: 12
    color: Pal.inside
    border.color: input.activeFocus ? c : Pal.seam2
    Ico { id: ic; x: 14; anchors.verticalCenter: parent.verticalCenter; name: f.icon; size: 17; color: Pal.haze }
    TextInput {
        id: input
        anchors.left: ic.right; anchors.leftMargin: 10
        anchors.right: parent.right; anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        font.family: Pal.font; font.pixelSize: f.fontSize
        color: Pal.ink
        selectionColor: f.c
        selectedTextColor: Pal.night
        clip: true
        Text { visible: !input.text; text: f.placeholder; font: input.font; color: Pal.ash }
        onAccepted: f.accepted()
        Keys.onEscapePressed: f.escaped()
    }
    function focus_() { input.forceActiveFocus(); input.selectAll(); }
}

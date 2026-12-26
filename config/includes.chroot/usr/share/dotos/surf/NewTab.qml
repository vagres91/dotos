// The new tab page: "Surf." with a search box and four quick links
import QtQuick
import org.dotos.ui

Rectangle {
    id: page
    property color accent: "#1fbf8f"
    signal go(string text)
    function focusSearch() { q.forceActiveFocus(); }
    gradient: Gradient {
        GradientStop { position: 0.45; color: Theme.hull }
        GradientStop { position: 1.15; color: Theme.mix(page.accent, Theme.hull, 0.34) }
    }
    Column {
        anchors.centerIn: parent
        width: Math.min(520, parent.width - 48)
        spacing: 22
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            Text { id: h; text: "Surf"; font.family: Theme.font; font.pixelSize: 76; font.weight: Font.Bold; font.letterSpacing: -4; color: Theme.ink }
            Text { text: "."; font: h.font; color: page.accent }
        }
        Rectangle {
            width: parent.width; height: 44; radius: 22
            color: Theme.inside
            border.color: q.activeFocus ? page.accent : Theme.seam2
            Glyph { id: lens; x: 14; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 18; color: Theme.haze }
            TextInput {
                id: q
                anchors.left: lens.right; anchors.leftMargin: 10
                anchors.right: parent.right; anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.font; font.pixelSize: 16
                color: Theme.ink; clip: true; selectionColor: page.accent
                focus: true
                Text { visible: !q.text; text: "Search or type an address"; font: q.font; color: Theme.ash }
                onAccepted: { page.go(text); text = ""; }
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            Repeater {
                model: ["github.com", "youtube.com", "kick.com", "wikipedia.org"]
                delegate: Rectangle {
                    required property string modelData
                    width: dl.implicitWidth + 30 + 26; height: 38; radius: 10
                    color: dm.containsMouse ? Theme.hull3 : Theme.hull2
                    border.color: dm.containsMouse ? Theme.seam3 : Theme.seam2
                    Glyph { x: 15; anchors.verticalCenter: parent.verticalCenter; name: "globe"; size: 17; color: Theme.ink }
                    Text { id: dl; x: 41; anchors.verticalCenter: parent.verticalCenter; text: modelData; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold; color: Theme.ink }
                    MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; onClicked: page.go(modelData) }
                }
            }
        }
    }
}

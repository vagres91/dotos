// What the installer shows while it copies Dotos to the disk
import QtQuick

Rectangle {
    id: show
    property bool activatedInCalamares: false
    property int at: 0
    color: "#0a0b0f"
    readonly property var slides: [
        ["Dotos is moving in.", "Your apps, your files and the moving Orbit, on your own disk."],
        ["Press Super for Core.", "Search apps, files and settings from anywhere."],
        ["Everything stays up to date.", "Dotos installs its updates by itself, in the background."],
        ["Keep a backup.", "Timeshift saves the system, so you can go back to a good day."]
    ]
    Timer { interval: 6000; repeat: true; running: show.activatedInCalamares; onTriggered: show.at = (show.at + 1) % show.slides.length }
    Column {
        anchors.centerIn: parent
        width: parent.width * 0.8
        spacing: 14
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: show.slides[show.at][0]
            font.family: "DM Sans"; font.pixelSize: 34; font.weight: Font.Bold
            color: "#ecedf2"
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: show.slides[show.at][1]
            font.family: "DM Sans"; font.pixelSize: 17
            color: "#9a9fb0"
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            Repeater {
                model: ["#2f93d6", "#ff5b37", "#8b4af0", "#19c0e6", "#5d67ee", "#6a2ae0", "#e5242f", "#f2b01e", "#e2449a"]
                Rectangle { required property string modelData; width: 8; height: 8; radius: 4; color: modelData }
            }
        }
    }
    function onActivate() { activatedInCalamares = true; }
    function onLeave() { activatedInCalamares = false; }
}

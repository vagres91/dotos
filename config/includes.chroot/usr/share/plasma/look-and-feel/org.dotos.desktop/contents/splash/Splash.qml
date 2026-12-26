import QtQuick

Rectangle {
    id: root
    color: "#0a0b0f"
    property int stage

    Image {
        id: logo
        anchors.centerIn: parent
        width: Math.min(root.width, root.height) * 0.24
        height: width
        source: "images/logo.png"
        smooth: true
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height / 2 + logo.height * 0.75
        spacing: 12
        Repeater {
            model: ["#2f93d6", "#ff5b37", "#8b4af0", "#19c0e6", "#5d67ee", "#6a2ae0", "#e5242f", "#f2b01e", "#e2449a"]
            Rectangle {
                required property int index
                required property string modelData
                width: 14; height: 14; radius: 7
                color: modelData
                opacity: 0.25
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    PauseAnimation { duration: 90 * index }
                    NumberAnimation { to: 1; duration: 300 }
                    NumberAnimation { to: 0.25; duration: 500 }
                    PauseAnimation { duration: 90 * (8 - index) }
                }
            }
        }
    }
}

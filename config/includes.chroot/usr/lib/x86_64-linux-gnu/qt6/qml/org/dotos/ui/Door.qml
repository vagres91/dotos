import QtQuick

Item {
    id: door
    property bool moving: true

    // The app colors twice in a row, sliding left by one length: no seam.
    component Flow: Item {
        id: flow
        property bool moving: true
        clip: true
        Row {
            Repeater {
                model: 2
                Rectangle {
                    width: 1600
                    height: 400
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#6a2ae0" }
                        GradientStop { position: 0.1; color: "#5d67ee" }
                        GradientStop { position: 0.2; color: "#2f93d6" }
                        GradientStop { position: 0.3; color: "#19c0e6" }
                        GradientStop { position: 0.4; color: "#1fbf8f" }
                        GradientStop { position: 0.5; color: "#f2b01e" }
                        GradientStop { position: 0.6; color: "#ff5b37" }
                        GradientStop { position: 0.7; color: "#e5242f" }
                        GradientStop { position: 0.8; color: "#e2449a" }
                        GradientStop { position: 0.9; color: "#8b4af0" }
                        GradientStop { position: 1.0; color: "#6a2ae0" }
                    }
                }
            }
            NumberAnimation on x { from: 0; to: -1600; duration: 40000; loops: Animation.Infinite; running: true; paused: !flow.moving }
        }
    }

    Flow {
        moving: door.moving
        y: 460; width: 1600; height: 342
        opacity: 0.55
        SequentialAnimation on opacity {
            loops: Animation.Infinite
            running: true
            paused: !door.moving
            NumberAnimation { from: 0.42; to: 0.68; duration: 9000; easing.type: Easing.InOutSine }
            NumberAnimation { from: 0.68; to: 0.42; duration: 9000; easing.type: Easing.InOutSine }
        }
    }
    Rectangle {
        y: 455; width: 1600; height: 343
        gradient: Gradient {
            GradientStop { position: 0; color: "#0a0b0f" }
            GradientStop { position: 0.45; color: Qt.alpha("#0a0b0f", 0.78) }
            GradientStop { position: 1; color: Qt.alpha("#0a0b0f", 0) }
        }
    }
    Flow { moving: door.moving; y: 802; width: 1600; height: 198; opacity: 0.1 }
    Flow { moving: door.moving; y: 797; width: 1600; height: 5 }
}

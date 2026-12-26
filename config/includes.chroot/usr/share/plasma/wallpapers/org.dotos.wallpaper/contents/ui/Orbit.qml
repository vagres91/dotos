import QtQuick
import QtQuick.Shapes

Item {
    id: orbit
    property bool moving: true
    readonly property real cx: 1130
    readonly property real cy: 620

    Repeater {
        model: [250, 345, 455, 575, 700, 840, 1000]
        Rectangle {
            required property int index
            required property int modelData
            x: orbit.cx - modelData
            y: orbit.cy - modelData
            width: 2 * modelData
            height: width
            radius: modelData
            color: "transparent"
            border.color: "#ecedf2"
            border.width: 1.5
            opacity: 0.2 - index * 0.024
            antialiasing: true
        }
    }

    Repeater {
        // ring, start angle, size, color
        model: [
            [250, 205, 15, "#1fbf8f"], [250, 322, 11, "#2f93d6"], [345, 238, 19, "#ff5b37"], [345, 160, 12, "#8b4af0"],
            [455, 196, 16, "#19c0e6"], [455, 285, 10, "#5d67ee"], [575, 216, 14, "#6a2ae0"], [575, 172, 18, "#e5242f"],
            [700, 203, 11, "#f2b01e"], [700, 247, 15, "#e2449a"]
        ]
        Item {
            id: arm
            required property var modelData
            readonly property real ring: modelData[0]
            readonly property real size: modelData[2]
            readonly property color tint: modelData[3]
            x: orbit.cx
            y: orbit.cy
            rotation: modelData[1]

            Shape {
                x: arm.ring - arm.size * 11
                y: -arm.size * 11
                width: arm.size * 22
                height: width
                ShapePath {
                    strokeWidth: -1
                    fillGradient: RadialGradient {
                        centerX: arm.size * 11; centerY: arm.size * 11
                        focalX: centerX; focalY: centerY
                        centerRadius: arm.size * 11
                        GradientStop { position: 0; color: Qt.alpha(arm.tint, 0.42) }
                        GradientStop { position: 0.35; color: Qt.alpha(arm.tint, 0.16) }
                        GradientStop { position: 0.7; color: Qt.alpha(arm.tint, 0.04) }
                        GradientStop { position: 1; color: Qt.alpha(arm.tint, 0) }
                    }
                    PathRectangle { width: arm.size * 22; height: arm.size * 22 }
                }
            }
            Rectangle {
                x: arm.ring - arm.size
                y: -arm.size
                width: 2 * arm.size
                height: width
                radius: arm.size
                color: arm.tint
                antialiasing: true
            }
            // Outer rings are slower, as in space.
            RotationAnimation on rotation {
                from: arm.modelData[1]
                to: arm.modelData[1] + 360
                duration: 60000 * Math.pow(arm.ring / 250, 1.5)
                loops: Animation.Infinite
                running: true
                paused: !orbit.moving
            }
        }
    }

    Shape {
        x: orbit.cx - 150
        y: orbit.cy - 150
        width: 300
        height: 300
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: 105; centerY: 84
                focalX: 105; focalY: 84
                centerRadius: 290
                GradientStop { position: 0; color: "#ffffff" }
                GradientStop { position: 0.75; color: "#c4c8d6" }
            }
            PathAngleArc { centerX: 150; centerY: 150; radiusX: 150; radiusY: 150; startAngle: 0; sweepAngle: 360 }
        }
    }
}

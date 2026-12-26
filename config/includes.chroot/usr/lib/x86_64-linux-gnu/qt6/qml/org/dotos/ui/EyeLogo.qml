// The Dotos mark drawn live. On the login screen it looks at the pointer like an eye:
// the ring leans a little (5/128 of the size, 10% easing per frame) and the dot looks further
// (another 14/128, 26% easing, livelier like a pupil). Full range at 220 px; back to the middle when the pointer leaves.
// Set "pointer" to the pointer position in this item's coordinates, or null.
import QtQuick

Item {
    id: eye
    property real size: 46
    property color color: Theme.ink
    property var pointer: null
    width: size
    height: size
    readonly property real u: size / 128

    property real vx: 0     // where the pointer is, as a direction (length 0..1)
    property real vy: 0
    property real rx: 0     // ring offset
    property real ry: 0
    property real px: 0     // dot offset, on top of the ring's
    property real py: 0
    onPointerChanged: {
        idle.restart();
        if (!pointer) { vx = 0; vy = 0; return; }
        const x = pointer.x - size / 2, y = pointer.y - size / 2, d = Math.hypot(x, y) || 1, k = Math.min(1, d / 220);
        vx = x / d * k;
        vy = y / d * k;
    }
    Timer { id: idle; interval: 2500; onTriggered: { eye.vx = 0; eye.vy = 0; } }
    FrameAnimation {
        running: Math.abs(eye.rx - eye.vx * 5 * eye.u) > 0.01 || Math.abs(eye.ry - eye.vy * 5 * eye.u) > 0.01
                 || Math.abs(eye.px - eye.vx * 14 * eye.u) > 0.01 || Math.abs(eye.py - eye.vy * 14 * eye.u) > 0.01
        onTriggered: {
            eye.rx += (eye.vx * 5 * eye.u - eye.rx) * 0.10;
            eye.ry += (eye.vy * 5 * eye.u - eye.ry) * 0.10;
            eye.px += (eye.vx * 14 * eye.u - eye.px) * 0.26;
            eye.py += (eye.vy * 14 * eye.u - eye.py) * 0.26;
        }
    }

    Rectangle {
        x: eye.size / 2 - width / 2 + eye.rx
        y: eye.size / 2 - height / 2 + eye.ry
        width: 2 * 55.9 * eye.u + 6.8 * eye.u
        height: width
        radius: width / 2
        color: "transparent"
        border.color: eye.color
        border.width: 6.8 * eye.u
    }
    Rectangle {
        width: 2 * 15.55 * eye.u
        height: width
        radius: width / 2
        x: eye.size / 2 - width / 2 + eye.rx + eye.px
        y: eye.size / 2 - height / 2 + eye.ry + eye.py
        color: eye.color
    }
}

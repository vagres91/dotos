// The Dotos mark drawn live; on the login screen the whole mark (ring and dot together) leans toward the pointer.
// Set "pointer" to the pointer position in this item's coordinates (or null to rest in the middle).
import QtQuick

Item {
    id: eye
    property real size: 46
    property color color: Theme.ink
    property var pointer: null
    width: size
    height: size
    readonly property real u: size / 128

    property real tx: 0
    property real ty: 0
    property real dx: 0
    property real dy: 0
    onPointerChanged: {
        idle.restart();
        if (!pointer) { tx = 0; ty = 0; return; }
        const vx = pointer.x - size / 2, vy = pointer.y - size / 2, d = Math.hypot(vx, vy) || 1;
        const reach = 11 * u * Math.min(1, d / 220);
        tx = vx / d * reach;
        ty = vy / d * reach;
    }
    Timer { id: idle; interval: 2500; onTriggered: { eye.tx = 0; eye.ty = 0; } }
    // ease about 18% of the way each frame
    FrameAnimation {
        running: Math.abs(eye.dx - eye.tx) > 0.01 || Math.abs(eye.dy - eye.ty) > 0.01
        onTriggered: { eye.dx += (eye.tx - eye.dx) * 0.18; eye.dy += (eye.ty - eye.dy) * 0.18; }
    }

    Rectangle {
        x: eye.size / 2 - width / 2 + eye.dx
        y: eye.size / 2 - height / 2 + eye.dy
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
        x: eye.size / 2 - width / 2 + eye.dx
        y: eye.size / 2 - height / 2 + eye.dy
        color: eye.color
    }
}

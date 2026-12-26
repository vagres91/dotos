// The on/off switch of the preview (.sw)
import QtQuick

Rectangle {
    id: s
    property bool checked: false
    property color c: Pal.ink
    signal toggled(bool checked)
    width: 46
    height: 28
    radius: 14
    color: checked ? c : Pal.seam3
    Behavior on color { ColorAnimation { duration: 150 } }
    Rectangle {
        width: 20; height: 20; radius: 10
        y: 4
        x: s.checked ? 22 : 4
        color: s.checked && Pal.tint(s.c, 1).hslLightness > 0.85 ? Pal.night : "#ffffff"
        Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 2 } }
    }
    MouseArea { anchors.fill: parent; onClicked: { s.checked = !s.checked; s.toggled(s.checked); } }
}

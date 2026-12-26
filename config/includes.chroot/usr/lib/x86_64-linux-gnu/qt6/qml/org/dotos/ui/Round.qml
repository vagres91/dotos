// A round icon: a line icon in a circle tinted with the app colour
import QtQuick

Rectangle {
    id: r
    property string icon
    property color c: Theme.ink
    property color on: Theme.night
    property real size: 36
    property real glyph: size / 2
    property real amount: 0.17   // how strong the tint is
    property bool filled: false   // selected: the circle takes the full colour
    width: size
    height: size
    radius: size / 2
    color: filled ? c : Theme.tint(c, amount)
    Behavior on color { ColorAnimation { duration: 120 } }
    Glyph {
        anchors.centerIn: parent
        name: r.icon
        size: r.glyph
        color: r.filled ? r.on : r.c
    }
}

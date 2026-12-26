// The Dotos logo, light (ink) or dark (night)
import QtQuick

Image {
    property bool dark: false
    property real size: 24
    width: size
    height: size
    sourceSize: Qt.size(256, 256)
    smooth: true
    mipmap: true
    source: Qt.resolvedUrl(dark ? "logo-night.png" : "logo-ink.png")
}

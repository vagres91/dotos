// Dotos colours and sizes, from DotBase's design system (.interface-design/system.md)
pragma Singleton
import QtQuick

QtObject {
    readonly property color night: "#0a0b0f"
    readonly property color inside: "#07080b"
    readonly property color hull: "#111319"
    readonly property color hull2: "#171a22"
    readonly property color hull3: "#1d212b"
    readonly property color seam: "#0fecedf2"
    readonly property color seam2: "#1aecedf2"
    readonly property color seam3: "#29ecedf2"
    readonly property color ink: "#ecedf2"
    readonly property color haze: "#9a9fb0"
    readonly property color ash: "#868b9d"
    readonly property color glass: "#e0111319"
    readonly property string font: "DM Sans"

    // a colour with the given opacity, like CSS color-mix(c n%, transparent)
    function tint(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    // c mixed into the background b, like color-mix(c n%, b)
    function mix(c, b, a) { return Qt.rgba(c.r * a + b.r * (1 - a), c.g * a + b.g * (1 - a), c.b * a + b.b * (1 - a), 1); }
}

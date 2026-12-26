// Colours of the built-in Dotos apps. Dark is DotBase "night"; light is the soft cream from the preview.
// Follows ~/.config/dotosrc [Look] theme, which Settings writes.
pragma Singleton
import QtQuick

QtObject {
    readonly property bool light: typeof Sys !== "undefined" && Sys !== null && Sys.light
    readonly property color night: light ? "#f4eee0" : "#0a0b0f"
    readonly property color inside: light ? "#ece5d2" : "#07080b"
    readonly property color hull: light ? "#fbf7ec" : "#111319"
    readonly property color hull2: light ? "#efe8d6" : "#171a22"
    readonly property color hull3: light ? "#fbf7ec" : "#1d212b"
    readonly property color seam: light ? "#0f2a2418" : "#0fecedf2"
    readonly property color seam2: light ? "#1a2a2418" : "#1aecedf2"
    readonly property color seam3: light ? "#292a2418" : "#29ecedf2"
    readonly property color ink: light ? "#1f1b13" : "#ecedf2"
    readonly property color haze: light ? "#5a5444" : "#9a9fb0"
    readonly property color ash: light ? "#6a644f" : "#868b9d"
    readonly property color shadow: light ? "#662a2418" : "#cc000000"
    readonly property string font: "DM Sans"
    readonly property string mono: "DejaVu Sans Mono"

    function tint(c, a) { c = Qt.lighter(c, 1); return Qt.rgba(c.r, c.g, c.b, a); }
    function mix(c, b, a) { c = Qt.lighter(c, 1); b = Qt.lighter(b, 1); return Qt.rgba(c.r * a + b.r * (1 - a), c.g * a + b.g * (1 - a), c.b * a + b.b * (1 - a), 1); }
}

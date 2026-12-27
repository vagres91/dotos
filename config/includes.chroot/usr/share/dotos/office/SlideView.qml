// One slide, drawn at 1280 x 720 and scaled to fit. Editable when edit is true.
import QtQuick
import org.dotos.kit

Item {
    id: v
    property var slide: ({ title: "", body: "", theme: 0, layout: "content" })
    property bool edit: false
    property real s: width / 1280
    signal changed(string key, string value)
    readonly property var themes: [
        // background, text, soft text, accent
        ["#0a0b0f", "#ecedf2", "#9a9fb0", "#f28c28"],
        ["#f4eee0", "#1f1b13", "#5a5444", "#c0601a"],
        ["#0f2a3d", "#ecf6ff", "#a6c3d8", "#19c0e6"],
        ["#1d1430", "#f3eeff", "#b9aed3", "#8b4af0"],
        ["#13261d", "#ecfff6", "#a5cdb9", "#1fbf8f"],
        ["#2b1414", "#fff0ee", "#d8aaa4", "#ff5b37"]
    ]
    readonly property var t: themes[Math.max(0, Math.min(themes.length - 1, slide.theme || 0))]
    clip: true
    Item {
        width: 1280; height: 720
        scale: v.s
        transformOrigin: Item.TopLeft
        Rectangle { anchors.fill: parent; color: v.t[0] }
        // the soft glow and the dot of Dotos in the corner
        Rectangle { x: 1280 - 260; y: -260; width: 520; height: 520; radius: 260; color: v.t[3]; opacity: 0.08 }
        Rectangle { x: 1180; y: 640; width: 26; height: 26; radius: 13; color: "transparent"; border.color: v.t[2]; border.width: 3
            Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: v.t[2] } }
        Rectangle { x: 96; y: v.slide.layout === "title" ? 300 : 96; width: 64; height: 6; radius: 3; color: v.t[3] }
        TextEdit {
            id: title
            x: 96; y: v.slide.layout === "title" ? 330 : 126
            width: 1088
            readOnly: !v.edit
            wrapMode: TextEdit.Wrap
            font.family: Pal.font; font.weight: Font.Bold
            font.pixelSize: v.slide.layout === "title" ? 84 : 60
            font.letterSpacing: -2
            color: v.t[1]
            selectionColor: v.t[3]
            text: v.slide.title || ""
            onTextChanged: if (activeFocus) v.changed("title", text)
            Text { visible: v.edit && !title.text; text: "Title"; font: title.font; color: v.t[2]; opacity: 0.5 }
        }
        TextEdit {
            id: body
            x: 96; y: title.y + title.height + (v.slide.layout === "title" ? 18 : 40)
            width: 1088
            height: 720 - y - 90
            readOnly: !v.edit
            wrapMode: TextEdit.Wrap
            font.family: Pal.font
            font.pixelSize: v.slide.layout === "title" ? 32 : 34
            color: v.t[2]
            selectionColor: v.t[3]
            text: v.slide.body || ""
            onTextChanged: if (activeFocus) v.changed("body", text)
            Text { visible: v.edit && !body.text; text: v.slide.layout === "title" ? "Subtitle" : "Write here. Each line is a point."; font: body.font; color: v.t[2]; opacity: 0.5 }
        }
    }
    function focusTitle() { title.forceActiveFocus(); }
}

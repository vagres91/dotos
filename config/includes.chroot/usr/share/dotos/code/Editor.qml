// One open file in Code: line numbers, coloured text, the cursor line marked, tab = 4 spaces, Enter keeps the indent.
import QtQuick
import org.dotos.kit
import org.dotos.code

Item {
    id: ed
    property string file
    property string initial
    property real fontSize: 14
    property bool wrap: false
    property color accent: "#5d67ee"
    property string saved: initial
    readonly property alias text: edit.text
    readonly property string path: file
    readonly property string name: file ? file.split("/").pop() : "Untitled"
    readonly property bool dirty: edit.text !== saved
    property int line: 1
    property int col: 1
    property string matchText: ""

    function focusText() { edit.forceActiveFocus(); }
    function selected() { return edit.selectedText; }
    function goLine(n) {
        const L = edit.text.split("\n");
        n = Math.max(1, Math.min(L.length, n || 1));
        let pos = 0;
        for (let i = 0; i < n - 1; i++) pos += L[i].length + 1;
        edit.cursorPosition = pos;
        focusText();
    }
    function highlight(q) {
        if (!q) { matchText = ""; return; }
        const t = edit.text.toLowerCase(), s = q.toLowerCase();
        let n = 0, i = t.indexOf(s);
        while (i >= 0 && n < 9999) { n++; i = t.indexOf(s, i + s.length); }
        matchText = n ? n + (n === 1 ? " match" : " matches") : "No matches";
    }
    function findNext(q, back) {
        if (!q) return;
        const t = edit.text.toLowerCase(), s = q.toLowerCase();
        let i = back ? t.lastIndexOf(s, Math.max(0, edit.selectionStart - 1)) : t.indexOf(s, edit.selectionEnd);
        if (i < 0) i = back ? t.lastIndexOf(s) : t.indexOf(s);
        if (i >= 0) { edit.select(i, i + q.length); }
    }
    function replaceOne(q, r) {
        if (!q) return;
        if (edit.selectedText.toLowerCase() === q.toLowerCase()) { const a = edit.selectionStart; edit.remove(a, edit.selectionEnd); edit.insert(a, r); edit.cursorPosition = a + r.length; }
        findNext(q, false);
        highlight(q);
    }
    function replaceAll(q, r) {
        if (!q) return 0;
        const esc = q.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
        const re = new RegExp(esc, "gi");
        const n = (edit.text.match(re) || []).length;
        if (n) { const nt = edit.text.replace(re, () => r), pos = edit.cursorPosition; edit.remove(0, edit.length); edit.insert(0, nt); edit.cursorPosition = Math.min(pos, edit.length); }
        highlight(q);
        return n;
    }

    readonly property real lineH: edit.lineCount ? edit.contentHeight / edit.lineCount : fontSize * 1.2

    Rectangle {
        id: gutter
        width: Math.max(3, String(edit.lineCount).length) * fontSize * 0.62 + 28
        height: parent.height
        color: Pal.night
        clip: true
        Column {
            y: 12 - flick.contentY
            Repeater {
                model: edit.lineCount
                delegate: Text {
                    required property int index
                    width: gutter.width - 14
                    height: ed.wrap ? undefined : ed.lineH
                    horizontalAlignment: Text.AlignRight
                    verticalAlignment: Text.AlignVCenter
                    text: index + 1
                    font.family: Pal.mono; font.pixelSize: ed.fontSize * 0.86
                    color: index + 1 === ed.line ? Pal.ink : Pal.ash
                    opacity: index + 1 === ed.line ? 1 : 0.6
                }
            }
        }
    }
    Flickable {
        id: flick
        anchors.left: gutter.right
        anchors.right: parent.right
        height: parent.height
        contentWidth: ed.wrap ? width : Math.max(width, edit.contentWidth + 40)
        contentHeight: edit.contentHeight + 24 + height * 0.4
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        function ensureVisible(r) {
            if (contentX >= r.x) contentX = Math.max(0, r.x - 20);
            else if (contentX + width <= r.x + r.width + 20) contentX = r.x + r.width + 20 - width;
            if (contentY >= r.y) contentY = Math.max(0, r.y - 12);
            else if (contentY + height <= r.y + r.height + 24) contentY = r.y + r.height + 24 - height;
        }
        // the line with the cursor
        Rectangle {
            y: edit.cursorRectangle.y + 12
            width: Math.max(flick.width, flick.contentWidth)
            height: edit.cursorRectangle.height
            color: Pal.tint(ed.accent, Pal.light ? 0.08 : 0.07)
            visible: edit.activeFocus && edit.selectedText === ""
        }
        TextEdit {
            id: edit
            x: 8; y: 12
            width: ed.wrap ? flick.width - 24 : Math.max(flick.width - 24, contentWidth)
            text: ed.initial
            font.family: Pal.mono
            font.pixelSize: ed.fontSize
            color: Pal.ink
            selectionColor: Pal.tint(ed.accent, 0.4)
            selectedTextColor: Pal.ink
            selectByMouse: true
            persistentSelection: true
            wrapMode: ed.wrap ? TextEdit.WrapAtWordBoundaryOrAnywhere : TextEdit.NoWrap
            textFormat: TextEdit.PlainText
            tabStopDistance: ed.fontSize * 0.6 * 4
            cursorDelegate: Rectangle { width: 2; color: ed.accent
                SequentialAnimation on opacity { running: edit.activeFocus; loops: Animation.Infinite
                    NumberAnimation { to: 1; duration: 0 } PauseAnimation { duration: 530 } NumberAnimation { to: 0; duration: 0 } PauseAnimation { duration: 530 } } }
            onCursorRectangleChanged: flick.ensureVisible(cursorRectangle)
            onCursorPositionChanged: {
                const before = text.slice(0, cursorPosition);
                ed.line = before.split("\n").length;
                ed.col = cursorPosition - before.lastIndexOf("\n");
            }
            Keys.onPressed: (e) => {
                if (e.key === Qt.Key_Tab && !(e.modifiers & Qt.ControlModifier)) {
                    e.accepted = true;
                    if (selectedText.indexOf("\n") >= 0) return indent(!(e.modifiers & Qt.ShiftModifier));
                    insert(cursorPosition, "    ");
                } else if (e.key === Qt.Key_Backtab) {
                    e.accepted = true; indent(false);
                } else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier)) {
                    e.accepted = true;
                    const before = text.slice(0, cursorPosition), lineStart = before.lastIndexOf("\n") + 1;
                    let ind = /^[ \t]*/.exec(before.slice(lineStart))[0];
                    if (/[{[(:]\s*$/.test(before)) ind += "    ";
                    if (selectedText) remove(selectionStart, selectionEnd);
                    insert(cursorPosition, "\n" + ind);
                } else if (e.key === Qt.Key_Backspace && !selectedText && !(e.modifiers & Qt.ControlModifier)) {
                    const before = text.slice(0, cursorPosition), lineStart = before.lastIndexOf("\n") + 1, cur = before.slice(lineStart);
                    if (cur.length && /^ +$/.test(cur)) { e.accepted = true; const n = ((cur.length - 1) % 4) + 1; remove(cursorPosition - n, cursorPosition); }
                } else if (e.key === Qt.Key_Slash && (e.modifiers & Qt.ControlModifier)) {
                    e.accepted = true; comment();
                } else if (e.key === Qt.Key_D && (e.modifiers & Qt.ControlModifier)) {
                    e.accepted = true;
                    const s = text.lastIndexOf("\n", cursorPosition - 1) + 1, f = text.indexOf("\n", cursorPosition), end = f < 0 ? length : f;
                    insert(end, "\n" + text.slice(s, end));
                }
            }
            function lineRange() {
                const s = text.lastIndexOf("\n", selectionStart - 1) + 1;
                let f = text.indexOf("\n", Math.max(selectionStart, selectionEnd - 1));
                if (f < 0) f = length;
                return [s, f];
            }
            function rewrite(fn) {
                const [s, f] = lineRange();
                const out = fn(text.slice(s, f).split("\n")).join("\n");
                remove(s, f); insert(s, out); select(s, s + out.length);
            }
            function indent(more) { rewrite(L => L.map(l => more ? "    " + l : l.replace(/^( {1,4}|\t)/, ""))); }
            function comment() {
                const e = (ed.file.split(".").pop() || "").toLowerCase();
                const mark = ["py", "sh", "bash", "rb", "toml", "yaml", "yml", "conf", "ini", "desktop"].indexOf(e) >= 0 ? "#" : "//";
                rewrite(L => { const all = L.filter(l => l.trim()).every(l => l.trim().indexOf(mark) === 0);
                    return L.map(l => !l.trim() ? l : all ? l.replace(new RegExp("^(\\s*)" + mark.replace(/\//g, "\\/") + " ?"), "$1") : l.replace(/^(\s*)/, "$1" + mark + " ")); });
            }
        }
        Highlighter {
            document: edit.textDocument
            language: ed.file.split("/").pop().indexOf(".") > 0 ? ed.file.split(".").pop() : ""
            light: Pal.light
        }
        MouseArea {
            anchors.fill: parent
            z: -1
            onPressed: (m) => { edit.forceActiveFocus(); edit.cursorPosition = edit.length; m.accepted = false; }
        }
    }
    Bar { flick: flick }
}

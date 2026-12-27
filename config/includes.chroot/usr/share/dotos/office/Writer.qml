// Writer: the Dotos word processor. A cream page on the night background, the tools above it.
// Opens and saves Word (.docx), text and web pages, and makes PDFs.
import QtQuick
import QtQuick.Window
import QtQuick.Dialogs
import org.dotos.kit

Window {
    id: app
    width: 1100
    height: 760
    minimumWidth: 560
    minimumHeight: 380
    visible: true
    color: Pal.night
    title: (dirty ? "● " : "") + (path ? path.split("/").pop() : "Untitled") + " — Writer"

    readonly property color c: "#2f93d6"
    property string path: ""
    property string saved: ""
    readonly property bool dirty: edit.text !== saved
    property real zoom: 1
    readonly property var sel: edit.cursorSelection

    function open_(p) {
        path = p;
        edit.text = Sys.openDoc(p);
        saved = edit.text;
        edit.cursorPosition = 0;
        edit.forceActiveFocus();
    }
    function newDoc() { path = ""; edit.text = ""; saved = edit.text; edit.forceActiveFocus(); }
    function save(as) {
        if (!path || as || !/\.(docx|txt|html?|md)$/i.test(path)) { saveDialog.open(); return; }
        if (Sys.saveDoc(path, edit.text)) { saved = edit.text; toast.show("Saved " + path.split("/").pop()); }
        else toast.show("Couldn’t save here. Try another folder.");
    }
    function pdf() { pdfDialog.open(); }
    function style(kind) {
        const f = sel.font;
        if (kind === "title") { f.pixelSize = 30; f.bold = true; }
        else if (kind === "head") { f.pixelSize = 21; f.bold = true; }
        else { f.pixelSize = 15; f.bold = false; }
        sel.font = f;
    }
    function toggle(k) { const f = sel.font; f[k] = !f[k]; sel.font = f; }
    function size(d) { const f = sel.font; f.pixelSize = Math.max(8, Math.min(72, (f.pixelSize > 0 ? f.pixelSize : 15) + d)); sel.font = f; }
    function bullet() {
        // a bullet at the start of each picked line
        const s = edit.selectionStart, e = edit.selectionEnd;
        const plain = edit.getText(0, edit.length);
        let a = plain.lastIndexOf("\u2029", s - 1) + 1;
        if (a < 0) a = 0;
        edit.insert(a, "•  ");
        edit.select(s + 3, e + 3);
    }

    FileDialog { id: openDialog; title: "Open a document"; nameFilters: ["Documents (*.docx *.odt *.txt *.html *.md)", "All files (*)"]
        onAccepted: app.open_(decodeURIComponent(selectedFile.toString().replace("file://", ""))) }
    FileDialog { id: saveDialog; title: "Save the document"; fileMode: FileDialog.SaveFile; defaultSuffix: "docx"
        nameFilters: ["Word document (*.docx)", "Text (*.txt)", "Web page (*.html)"]
        onAccepted: { app.path = decodeURIComponent(selectedFile.toString().replace("file://", "")); app.save(false); } }
    FileDialog { id: pdfDialog; title: "Save as PDF"; fileMode: FileDialog.SaveFile; defaultSuffix: "pdf"; nameFilters: ["PDF (*.pdf)"]
        onAccepted: { const p = decodeURIComponent(selectedFile.toString().replace("file://", "")); toast.show(Sys.htmlToPdf(edit.text, p) ? "PDF saved" : "Couldn’t make the PDF"); } }

    Shortcut { sequence: "Ctrl+N"; onActivated: app.newDoc() }
    Shortcut { sequence: "Ctrl+O"; onActivated: openDialog.open() }
    Shortcut { sequence: "Ctrl+S"; onActivated: app.save(false) }
    Shortcut { sequence: "Ctrl+Shift+S"; onActivated: app.save(true) }
    Shortcut { sequence: "Ctrl+P"; onActivated: app.pdf() }
    Shortcut { sequence: "Ctrl+B"; onActivated: app.toggle("bold") }
    Shortcut { sequence: "Ctrl+I"; onActivated: app.toggle("italic") }
    Shortcut { sequence: "Ctrl+U"; onActivated: app.toggle("underline") }
    Shortcut { sequences: ["Ctrl++", "Ctrl+="]; onActivated: app.zoom = Math.min(2, app.zoom + 0.1) }
    Shortcut { sequence: "Ctrl+-"; onActivated: app.zoom = Math.max(0.5, app.zoom - 0.1) }

    Component.onCompleted: {
        const a = Sys.args.filter(x => !x.startsWith("-"))[0];
        if (a) open_(a); else { edit.text = ""; saved = edit.text; edit.forceActiveFocus(); }
    }

    AppTop {
        id: top
        icon: "fileText"; name: "Writer"; c: app.c
        file: app.path ? app.path.split("/").pop() : ""
        dirty: app.dirty
        actions: [
            TextBtn { text: "PDF"; icon: "fileDown"; onClicked: app.pdf() },
            TextBtn { text: "Save"; icon: "save"; main: true; c: app.c; on: "#ffffff"; onClicked: app.save(false) }
        ]
        Btn { icon: "plus"; tip: "New"; onClicked: app.newDoc() }
        Btn { icon: "folderOpen"; tip: "Open"; onClicked: openDialog.open() }
        Sep {}
        Btn { icon: "undo"; enabled_: edit.canUndo; onClicked: edit.undo() }
        Btn { icon: "redo"; enabled_: edit.canRedo; onClicked: edit.redo() }
        Sep {}
        Seg {
            options: [["text", "Text"], ["head", "Heading"], ["title", "Title"]]
            value: app.sel.font.pixelSize >= 28 ? "title" : app.sel.font.pixelSize >= 19 ? "head" : "text"
            onPicked: (v) => app.style(v)
        }
        Sep {}
        Btn { icon: "minus"; onClicked: app.size(-1) }
        Text { anchors.verticalCenter: parent.verticalCenter; width: 30; horizontalAlignment: Text.AlignHCenter
            text: Math.round(app.sel.font.pixelSize > 0 ? app.sel.font.pixelSize : 15); font.family: Pal.font; font.pixelSize: 14; color: Pal.ink }
        Btn { icon: "plus"; onClicked: app.size(1) }
        Sep {}
        Btn { icon: "bold"; on: app.sel.font.bold; onClicked: app.toggle("bold") }
        Btn { icon: "italic"; on: app.sel.font.italic; onClicked: app.toggle("italic") }
        Btn { icon: "underline"; on: app.sel.font.underline; onClicked: app.toggle("underline") }
        Btn { icon: "listBullets"; onClicked: app.bullet() }
        Sep {}
        Btn { icon: "alignLeft"; on: app.sel.alignment === Qt.AlignLeft; onClicked: app.sel.alignment = Qt.AlignLeft }
        Btn { icon: "alignCenter"; on: app.sel.alignment === Qt.AlignHCenter; onClicked: app.sel.alignment = Qt.AlignHCenter }
        Btn { icon: "alignRight"; on: app.sel.alignment === Qt.AlignRight; onClicked: app.sel.alignment = Qt.AlignRight }
        Sep {}
        Row {
            spacing: 6
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: ["#1f1b13", "#2f93d6", "#e5242f", "#1f9e62", "#8b4af0", "#e8811a"]
                delegate: Rectangle {
                    required property string modelData
                    width: 22; height: 22; radius: 11; color: modelData
                    border.color: Pal.seam3; border.width: Qt.colorEqual(app.sel.color, modelData) ? 2 : 1
                    MouseArea { anchors.fill: parent; onClicked: app.sel.color = parent.modelData }
                }
            }
        }
    }

    // ---- the page ----
    Flickable {
        id: view
        anchors.top: top.bottom
        anchors.bottom: status.top
        width: parent.width
        contentWidth: Math.max(width, pageBox.width + 80)
        contentHeight: pageBox.height + 80
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Item {
            id: pageBox
            x: Math.max(40, (view.width - width) / 2)
            y: 40
            width: 794 * app.zoom
            height: Math.max(1123 * app.zoom, (edit.contentHeight + 192) * app.zoom)
            Rectangle {
                anchors.fill: parent
                anchors.margins: -1
                radius: 4
                color: "transparent"
                border.color: Pal.seam2
            }
            Rectangle {
                width: 794
                height: pageBox.height / app.zoom
                scale: app.zoom
                transformOrigin: Item.TopLeft
                color: "#fbf7ec"
                radius: 3
                TextEdit {
                    id: edit
                    x: 96; y: 96
                    width: parent.width - 192
                    textFormat: TextEdit.RichText
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    persistentSelection: true
                    font.family: Pal.font
                    font.pixelSize: 15
                    color: "#1f1b13"
                    selectionColor: Pal.tint(app.c, 0.35)
                    selectedTextColor: "#1f1b13"
                    onCursorRectangleChanged: {
                        const y = (cursorRectangle.y + 96) * app.zoom + pageBox.y;
                        if (y < view.contentY + 20) view.contentY = Math.max(0, y - 40);
                        else if (y + 40 > view.contentY + view.height) view.contentY = y + 60 - view.height;
                    }
                    Text { visible: edit.length === 0; text: "Start writing…"; font: edit.font; color: "#a59f8c" }
                }
                MouseArea { anchors.fill: parent; z: -1; onClicked: { edit.forceActiveFocus(); edit.cursorPosition = edit.length; } }
            }
        }
    }
    Bar { flick: view }

    Rectangle {
        id: status
        anchors.bottom: parent.bottom
        width: parent.width
        height: 30
        color: "transparent"
        Rectangle { width: parent.width; height: 1; color: Pal.seam }
        readonly property int words: { const t = edit.getText(0, edit.length).trim(); return t ? t.split(/\s+/).length : 0; }
        Text { x: 16; anchors.verticalCenter: parent.verticalCenter; text: status.words + (status.words === 1 ? " word" : " words"); font.family: Pal.font; font.pixelSize: 13; color: Pal.haze }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Btn { implicitWidth: 26; implicitHeight: 24; icon: "zoomOut"; iconSize: 14; onClicked: app.zoom = Math.max(0.5, app.zoom - 0.1) }
            Text { anchors.verticalCenter: parent.verticalCenter; width: 44; horizontalAlignment: Text.AlignHCenter; text: Math.round(app.zoom * 100) + "%"; font.family: Pal.font; font.pixelSize: 13; color: Pal.haze }
            Btn { implicitWidth: 26; implicitHeight: 24; icon: "zoomIn"; iconSize: 14; onClicked: app.zoom = Math.min(2, app.zoom + 0.1) }
        }
    }
    Toast { id: toast }
}

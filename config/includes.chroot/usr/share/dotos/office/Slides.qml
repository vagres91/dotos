// Slides: the Dotos presentation app. Slides on the side, the slide in the middle, full-screen showing, PDF out.
import QtQuick
import QtQuick.Window
import QtQuick.Dialogs
import org.dotos.kit

Window {
    id: app
    width: 1160
    height: 740
    minimumWidth: 640
    minimumHeight: 420
    visible: true
    color: Pal.night
    title: (dirty ? "● " : "") + (path ? path.split("/").pop() : "Untitled") + " — Slides"

    readonly property color c: "#f28c28"
    property string path: ""
    property bool dirty: false
    property int at: 0
    property var slides: [{ title: "", body: "", theme: 0, layout: "title" }]
    readonly property var cur: slides[Math.min(at, slides.length - 1)]

    function put(i, k, v) { const L = slides.slice(); L[i] = Object.assign({}, L[i]); L[i][k] = v; slides = L; dirty = true; }
    function add() { const L = slides.slice(); L.splice(at + 1, 0, { title: "", body: "", theme: cur.theme, layout: "content" }); slides = L; at++; dirty = true; Qt.callLater(() => canvas.focusTitle()); }
    function dup() { const L = slides.slice(); L.splice(at + 1, 0, Object.assign({}, cur)); slides = L; at++; dirty = true; }
    function del() { if (slides.length < 2) return; const L = slides.slice(); L.splice(at, 1); slides = L; at = Math.min(at, L.length - 1); dirty = true; }
    function move(d) { const j = at + d; if (j < 0 || j >= slides.length) return; const L = slides.slice(); const x = L[at]; L[at] = L[j]; L[j] = x; slides = L; at = j; dirty = true; }
    function newDeck() { slides = [{ title: "", body: "", theme: 0, layout: "title" }]; at = 0; path = ""; dirty = false; }
    function load(p) {
        try { const d = JSON.parse(Sys.openText(p)); if (d && d.slides && d.slides.length) { slides = d.slides; at = 0; path = p; dirty = false; return; } } catch (e) {}
        toast.show("This file can’t be opened");
    }
    function save(as) {
        if (!path || as || !/\.dslides$/i.test(path)) { saveDialog.open(); return; }
        if (Sys.saveText(path, JSON.stringify({ app: "Dotos Slides", version: 1, slides: slides }, null, 1))) { dirty = false; toast.show("Saved " + path.split("/").pop()); }
        else toast.show("Couldn’t save here. Try another folder.");
    }
    // PDF: a picture of every slide, one per page
    property var shots: []
    property string pdfPath: ""
    function pdf(p) { pdfPath = p; shots = []; shooter.i = 0; shooter.next(); }
    Item {
        id: shooter
        property int i: 0
        x: -4000; width: 1280; height: 720
        SlideView { id: shotView; anchors.fill: parent; slide: app.slides[Math.min(shooter.i, app.slides.length - 1)] }
        function next() {
            if (i >= app.slides.length) { toast.show(Sys.imagesToPdf(app.pdfPath, app.shots) ? "PDF saved" : "Couldn’t make the PDF"); return; }
            shotView.slide = app.slides[i];
            Qt.callLater(() => shotView.grabToImage(r => {
                const f = Sys.tempDir() + "/slide-" + i + ".png";
                r.saveToFile(f);
                app.shots = app.shots.concat([f]);
                i++;
                next();
            }, Qt.size(1920, 1080)));
        }
    }

    FileDialog { id: openDialog; title: "Open slides"; nameFilters: ["Dotos slides (*.dslides)", "All files (*)"]
        onAccepted: app.load(decodeURIComponent(selectedFile.toString().replace("file://", ""))) }
    FileDialog { id: saveDialog; title: "Save the slides"; fileMode: FileDialog.SaveFile; defaultSuffix: "dslides"; nameFilters: ["Dotos slides (*.dslides)"]
        onAccepted: { app.path = decodeURIComponent(selectedFile.toString().replace("file://", "")); app.save(false); } }
    FileDialog { id: pdfDialog; title: "Save as PDF"; fileMode: FileDialog.SaveFile; defaultSuffix: "pdf"; nameFilters: ["PDF (*.pdf)"]
        onAccepted: app.pdf(decodeURIComponent(selectedFile.toString().replace("file://", ""))) }

    Component.onCompleted: { const a = Sys.args.filter(x => !x.startsWith("-"))[0]; if (a) load(a); }
    Shortcut { sequence: "Ctrl+N"; onActivated: app.newDeck() }
    Shortcut { sequence: "Ctrl+O"; onActivated: openDialog.open() }
    Shortcut { sequence: "Ctrl+S"; onActivated: app.save(false) }
    Shortcut { sequence: "Ctrl+M"; onActivated: app.add() }
    Shortcut { sequences: ["F5"]; onActivated: show.start(0) }

    AppTop {
        id: top
        icon: "presentation"; name: "Slides"; c: app.c
        file: app.path ? app.path.split("/").pop() : ""
        dirty: app.dirty
        actions: [
            TextBtn { text: "PDF"; icon: "fileDown"; onClicked: pdfDialog.open() },
            TextBtn { text: "Present"; icon: "play"; onClicked: show.start(app.at) },
            TextBtn { text: "Save"; icon: "save"; main: true; c: app.c; on: "#ffffff"; onClicked: app.save(false) }
        ]
        Btn { icon: "plus"; text: "Slide"; onClicked: app.add() }
        Btn { icon: "copy"; onClicked: app.dup() }
        Btn { icon: "trash"; enabled_: app.slides.length > 1; onClicked: app.del() }
        Sep {}
        Btn { icon: "folderOpen"; onClicked: openDialog.open() }
        Sep {}
        Seg { options: [["title", "Title"], ["content", "Points"]]; value: app.cur.layout || "content"; onPicked: (v) => app.put(app.at, "layout", v) }
        Sep {}
        Row {
            spacing: 6
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: canvas.themes
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: 26; height: 26; radius: 8; color: modelData[0]
                    border.color: (app.cur.theme || 0) === index ? app.c : Pal.seam3; border.width: (app.cur.theme || 0) === index ? 2 : 1
                    Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: parent.modelData[3] }
                    MouseArea { anchors.fill: parent; onClicked: app.put(app.at, "theme", parent.index) }
                }
            }
        }
    }

    // ---- slides on the side ----
    Item {
        id: side
        anchors.top: top.bottom
        anchors.bottom: parent.bottom
        width: 214
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Pal.seam }
        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10
            clip: true
            model: app.slides.length
            delegate: Item {
                required property int index
                width: list.width
                height: 112
                Text { y: 4; text: index + 1; font.family: Pal.font; font.pixelSize: 12; color: app.at === index ? app.c : Pal.ash }
                Rectangle {
                    x: 18; width: parent.width - 18; height: width * 9 / 16
                    radius: 8; color: "transparent"
                    border.color: app.at === index ? app.c : Pal.seam2; border.width: app.at === index ? 2 : 1
                    SlideView { anchors.fill: parent; anchors.margins: 2; slide: app.slides[index] }
                    MouseArea { anchors.fill: parent; onClicked: app.at = index }
                }
            }
        }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4
            Btn { icon: "left"; rotation: 90; onClicked: app.move(-1) }
            Btn { icon: "right"; rotation: 90; onClicked: app.move(1) }
        }
    }

    // ---- the slide ----
    Item {
        id: stage
        anchors.top: top.bottom
        anchors.bottom: parent.bottom
        anchors.left: side.right
        anchors.right: parent.right
        readonly property real fit: Math.min(width - 64, (height - 64) * 16 / 9)
        Rectangle {
            anchors.centerIn: canvas
            width: canvas.width + 2; height: canvas.height + 2
            radius: 6; color: "transparent"; border.color: Pal.seam2
        }
        SlideView {
            id: canvas
            anchors.centerIn: parent
            width: stage.fit; height: width * 9 / 16
            edit: true
            slide: app.cur
            onChanged: (k, v) => { const L = app.slides.slice(); L[app.at] = Object.assign({}, L[app.at]); L[app.at][k] = v; app.slides = L; app.dirty = true; }
        }
    }

    // ---- showing: full screen, arrows and clicks go on, Esc ends ----
    Window {
        id: show
        property int i: 0
        color: "black"
        visibility: Window.Hidden
        function start(n) { i = n; visibility = Window.FullScreen; showFocus.forceActiveFocus(); }
        SlideView {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height * 16 / 9); height: width * 9 / 16
            slide: app.slides[Math.min(show.i, app.slides.length - 1)]
        }
        Item {
            id: showFocus
            anchors.fill: parent
            focus: true
            Keys.onPressed: (e) => {
                if (e.key === Qt.Key_Escape) show.visibility = Window.Hidden;
                else if ([Qt.Key_Right, Qt.Key_Down, Qt.Key_Space, Qt.Key_PageDown, Qt.Key_Return].indexOf(e.key) >= 0) { if (show.i < app.slides.length - 1) show.i++; else show.visibility = Window.Hidden; }
                else if ([Qt.Key_Left, Qt.Key_Up, Qt.Key_PageUp, Qt.Key_Backspace].indexOf(e.key) >= 0) show.i = Math.max(0, show.i - 1);
            }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (m) => { if (m.button === Qt.RightButton) show.i = Math.max(0, show.i - 1); else if (show.i < app.slides.length - 1) show.i++; else show.visibility = Window.Hidden; } }
        }
    }
    Toast { id: toast }
}

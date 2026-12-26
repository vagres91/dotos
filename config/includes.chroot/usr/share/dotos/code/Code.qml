// Code: the light Dotos code editor. A folder on the side, tabs, coloured code, find and replace, Git branch.
import QtQuick
import QtQuick.Window
import QtQuick.Dialogs
import org.dotos.ui
import org.dotos.kit
import org.dotos.code

Window {
    id: app
    width: 1100
    height: 720
    minimumWidth: 520
    minimumHeight: 340
    visible: true
    color: Pal.night
    title: (cur ? (cur.dirty ? "● " : "") + cur.name : "Code") + (folder ? " — " + folder.split("/").pop() : "") + " — Code"

    readonly property color c: "#5d67ee"
    property string folder: ""
    property bool sideOpen: true
    property real fontSize: Number(Sys.conf("Code", "fontSize", "14"))
    property bool wrap: Sys.conf("Code", "wrap", "false") === "true"
    property int at: -1
    property string branch: ""
    property var tree: []
    property var openDirs: ({})
    readonly property var cur: at >= 0 && editors.count > at ? editors.itemAt(at) : null
    onFontSizeChanged: Sys.setConf("Code", "fontSize", fontSize)
    onWrapChanged: Sys.setConf("Code", "wrap", wrap)

    ListModel { id: tabs }

    function ext(p) { const n = p.split("/").pop(); return n.indexOf(".") > 0 ? n.split(".").pop() : (n === "Makefile" ? "sh" : ""); }
    function langName(p) {
        const e = ext(p).toLowerCase();
        return ({ py: "Python", js: "JavaScript", mjs: "JavaScript", ts: "TypeScript", qml: "QML", json: "JSON", sh: "Shell", bash: "Shell", c: "C", h: "C", cpp: "C++",
                  rs: "Rust", go: "Go", html: "HTML", css: "CSS", md: "Markdown", toml: "TOML", yaml: "YAML", yml: "YAML", xml: "XML", java: "Java", kt: "Kotlin",
                  rb: "Ruby", lua: "Lua", php: "PHP", conf: "Config", ini: "Config", desktop: "Desktop file", txt: "Text" })[e] || (e ? e.toUpperCase() : "Text");
    }
    function openFile(p) {
        for (let i = 0; i < tabs.count; i++) if (tabs.get(i).path === p) { at = i; return; }
        tabs.append({ path: p, text: p ? Sys.read(p) : "" });
        at = tabs.count - 1;
        Qt.callLater(() => { if (cur) cur.focusText(); });
    }
    function newFile() { tabs.append({ path: "", text: "" }); at = tabs.count - 1; Qt.callLater(() => cur.focusText()); }
    property int closing: -1
    function closeTab(i) {
        const e = editors.itemAt(i);
        if (e && e.dirty && closing !== i) { closing = i; toast("Not saved. Close again to throw away the changes, or press Ctrl+S."); return; }
        closing = -1;
        tabs.remove(i);
        if (at >= tabs.count) at = tabs.count - 1;
        else if (i < at) at--;
    }
    function save(as) {
        if (!cur) return;
        if (!cur.path || as) { saveDialog.open(); return; }
        if (Sys.write(cur.path, cur.text)) { cur.saved = cur.text; toast("Saved " + cur.name); loadTree(); }
        else toast("Couldn’t save " + cur.name);
    }
    function openFolder(p) {
        folder = p;
        openDirs = {};
        Sys.setConf("Code", "folder", p);
        loadTree();
        branch = Sys.run(["git", "-C", p, "rev-parse", "--abbrev-ref", "HEAD"]).trim();
    }
    function loadTree() {
        if (!folder) { tree = []; return; }
        const out = [];
        const walk = (dir, depth) => {
            const L = Sys.list(dir, false).sort((a, b) => (b.dir - a.dir) || a.name.localeCompare(b.name, "tr", { numeric: true }));
            L.forEach(e => {
                if (e.name === "node_modules" || e.name === "__pycache__") return;
                out.push({ e: e, depth: depth });
                if (e.dir && openDirs[e.path]) walk(e.path, depth + 1);
            });
        };
        walk(folder, 0);
        tree = out;
    }
    function toast(s) { toastBox.show(s); }

    Component.onCompleted: {
        const a = Sys.args.filter(x => !x.startsWith("-"));
        a.forEach(p => { p = decodeURIComponent(p.replace(/^file:\/\//, "")); if (Sys.isDir(p)) openFolder(p); else openFile(p); });
        if (!folder) {
            const last = Sys.conf("Code", "folder", "");
            if (a.length && !Sys.isDir(a[0])) openFolder(Sys.parent(a[0]));
            else if (last && Sys.isDir(last)) openFolder(last);
        }
        if (!tabs.count) newFile();
    }

    FileDialog { id: openDialog; title: "Open a file"; onAccepted: app.openFile(decodeURIComponent(selectedFile.toString().replace("file://", ""))) }
    FolderDialog { id: folderDialog; title: "Open a folder"; onAccepted: app.openFolder(decodeURIComponent(selectedFolder.toString().replace("file://", ""))) }
    FileDialog {
        id: saveDialog
        title: "Save as"
        fileMode: FileDialog.SaveFile
        currentFolder: "file://" + (app.folder || Sys.home)
        onAccepted: {
            const p = decodeURIComponent(selectedFile.toString().replace("file://", ""));
            if (Sys.write(p, app.cur.text)) { tabs.setProperty(app.at, "path", p); app.cur.saved = app.cur.text; app.toast("Saved " + app.cur.name); app.loadTree(); }
        }
    }

    function menuList() {
        return [["plus", "New file", newFile, "Ctrl+N"], ["fileText", "Open file…", () => openDialog.open(), "Ctrl+O"], ["folderOpen", "Open folder…", () => folderDialog.open(), "Ctrl+Shift+O"], 0,
            ["save", "Save", () => save(false), "Ctrl+S", { off: !cur }], ["save", "Save as…", () => save(true), "Ctrl+Shift+S", { off: !cur }], 0,
            ["search", "Find", () => findBar.show(false), "Ctrl+F"], ["replace", "Replace", () => findBar.show(true), "Ctrl+H"], ["", "Go to line…", () => findBar.showLine(), "Ctrl+G"], 0,
            ["panelside", "Show the folder", () => sideOpen = !sideOpen, "Ctrl+B", { on: sideOpen }], ["", "Wrap long lines", () => wrap = !wrap, "Alt+Z", { on: wrap }],
            ["zoomIn", "Bigger text", () => fontSize = Math.min(30, fontSize + 1), "Ctrl++"], ["zoomOut", "Smaller text", () => fontSize = Math.max(9, fontSize - 1), "Ctrl+-"], 0,
            ["terminal", "Open Terminal here", () => Sys.start(["dotos-terminal", "--dir", folder || (cur && cur.path ? Sys.parent(cur.path) : Sys.home)]), "Ctrl+`"],
            ["folder", "Show in Files", () => Sys.start(["dotos-files", cur && cur.path ? cur.path : folder || Sys.home])], 0,
            ["x", "Close tab", () => closeTab(at), "Ctrl+W", { off: at < 0 }]];
    }

    Shortcut { sequence: "Ctrl+S"; onActivated: app.save(false) }
    Shortcut { sequence: "Ctrl+Shift+S"; onActivated: app.save(true) }
    Shortcut { sequence: "Ctrl+N"; onActivated: app.newFile() }
    Shortcut { sequence: "Ctrl+O"; onActivated: openDialog.open() }
    Shortcut { sequence: "Ctrl+Shift+O"; onActivated: folderDialog.open() }
    Shortcut { sequence: "Ctrl+W"; onActivated: if (app.at >= 0) app.closeTab(app.at) }
    Shortcut { sequence: "Ctrl+F"; onActivated: findBar.show(false) }
    Shortcut { sequence: "Ctrl+H"; onActivated: findBar.show(true) }
    Shortcut { sequence: "Ctrl+G"; onActivated: findBar.showLine() }
    Shortcut { sequence: "Ctrl+B"; onActivated: app.sideOpen = !app.sideOpen }
    Shortcut { sequence: "Alt+Z"; onActivated: app.wrap = !app.wrap }
    Shortcut { sequences: ["Ctrl++", "Ctrl+="]; onActivated: app.fontSize = Math.min(30, app.fontSize + 1) }
    Shortcut { sequence: "Ctrl+-"; onActivated: app.fontSize = Math.max(9, app.fontSize - 1) }
    Shortcut { sequence: "Ctrl+`"; onActivated: Sys.start(["dotos-terminal", "--dir", app.folder || Sys.home]) }
    Shortcut { sequence: "Ctrl+Tab"; onActivated: if (tabs.count) app.at = (app.at + 1) % tabs.count }
    Shortcut { sequence: "Ctrl+Shift+Tab"; onActivated: if (tabs.count) app.at = (app.at + tabs.count - 1) % tabs.count }

    // ---- toolbar and tabs in one row ----
    Rectangle {
        id: top
        width: parent.width
        height: 49
        color: Pal.hull
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Pal.seam2 }
        Row {
            id: lb
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Btn { icon: "panelside"; on: app.sideOpen; onClicked: app.sideOpen = !app.sideOpen }
            Btn { icon: "plus"; onClicked: app.newFile() }
        }
        Flickable {
            id: tabFlick
            anchors.left: lb.right; anchors.leftMargin: 8
            anchors.right: rb.left; anchors.rightMargin: 8
            height: parent.height
            contentWidth: tabRow.width
            clip: true
            flickableDirection: Flickable.HorizontalFlick
            interactive: contentWidth > width
            Row {
                id: tabRow
                height: parent.height
                spacing: 3
                Repeater {
                    model: tabs
                    delegate: Rectangle {
                        required property int index
                        required property string path
                        readonly property bool on: index === app.at
                        readonly property var ed: editors.count > index ? editors.itemAt(index) : null
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(220, tl.implicitWidth + 62)
                        height: 34
                        radius: 9
                        color: on ? Pal.tint(app.c, 0.17) : (tm.containsMouse ? Pal.seam : "transparent")
                        border.color: on ? Pal.tint(app.c, 0.5) : "transparent"
                        Ico { id: ti; x: 11; anchors.verticalCenter: parent.verticalCenter; name: "code"; size: 14; color: parent.on ? app.c : Pal.haze }
                        Text { id: tl; anchors.left: ti.right; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 150); elide: Text.ElideMiddle
                            text: path ? path.split("/").pop() : "Untitled"; color: parent.on ? Pal.ink : Pal.haze; font.family: Pal.font; font.pixelSize: 14 }
                        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            onClicked: (m) => m.button === Qt.MiddleButton ? app.closeTab(index) : app.at = index }
                        Item {
                            anchors.right: parent.right; anchors.rightMargin: 3
                            anchors.verticalCenter: parent.verticalCenter
                            width: 26; height: 26
                            Rectangle { visible: parent.parent.ed && parent.parent.ed.dirty && !cx.containsMouse; anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: Pal.ink }
                            Rectangle { anchors.fill: parent; radius: 7; color: cx.containsMouse ? Pal.seam2 : "transparent"
                                Ico { anchors.centerIn: parent; visible: !(parent.parent.parent.ed && parent.parent.parent.ed.dirty) || cx.containsMouse; name: "x"; size: 12; color: Pal.haze } }
                            MouseArea { id: cx; anchors.fill: parent; hoverEnabled: true; onClicked: app.closeTab(index) }
                        }
                    }
                }
            }
        }
        Row {
            id: rb
            anchors.right: parent.right; anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Btn { icon: "save"; enabled_: !!app.cur && app.cur.dirty; onClicked: app.save(false) }
            Btn { icon: "search"; on: findBar.visible; onClicked: findBar.visible ? findBar.hide() : findBar.show(false) }
            Btn { id: moreBtn; icon: "morecircle"; onClicked: { const p = moreBtn.mapToItem(app.contentItem, 0, moreBtn.height + 6); menu.openAt(app.menuList(), Math.max(6, p.x + moreBtn.width - 270), p.y); } }
        }
    }

    // ---- folder ----
    Rectangle {
        id: side
        anchors.top: top.bottom
        anchors.bottom: stat.top
        width: app.sideOpen && app.width > 600 ? 240 : 0
        visible: width > 0
        color: Pal.hull
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Pal.seam2 }
        Item {
            id: sideHead
            width: parent.width
            height: 40
            Text { x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 60; elide: Text.ElideRight
                text: app.folder ? app.folder.split("/").pop().toUpperCase() : "NO FOLDER"; font.family: Pal.font; font.pixelSize: 12; font.weight: Font.Bold; font.letterSpacing: 0.6; color: Pal.ash }
            Btn { anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; implicitWidth: 30; implicitHeight: 30; icon: "folderOpen"; iconSize: 15; iconColor: Pal.haze; onClicked: folderDialog.open() }
        }
        Column {
            visible: !app.folder
            anchors.top: sideHead.bottom; anchors.topMargin: 12
            x: 14; width: parent.width - 28
            spacing: 12
            Text { width: parent.width; wrapMode: Text.Wrap; text: "Open a folder to see its files here."; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
            TextBtn { text: "Open folder"; main: true; c: app.c; on: "#ffffff"; onClicked: folderDialog.open() }
        }
        ListView {
            id: treeView
            anchors.top: sideHead.bottom
            anchors.bottom: parent.bottom
            width: parent.width - 1
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: app.tree
            delegate: Rectangle {
                required property var modelData
                readonly property var e: modelData.e
                readonly property bool on: app.cur && app.cur.path === e.path
                width: treeView.width - 12
                x: 6
                height: 30
                radius: 7
                color: on ? Pal.tint(app.c, 0.17) : (trm.containsMouse ? Pal.seam : "transparent")
                Row {
                    x: 8 + modelData.depth * 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    Ico { visible: e.dir; name: app.openDirs[e.path] ? "chevDown" : "right"; size: 13; color: Pal.ash; anchors.verticalCenter: parent.verticalCenter }
                    Item { visible: !e.dir; width: 13; height: 1 }
                    Ico { name: e.dir ? "folder" : e.kind === "code" ? "code" : e.icon; size: 15; color: e.dir ? "#2f93d6" : Pal.haze; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: e.name; font.family: Pal.font; font.pixelSize: 14; color: parent.parent.on ? Pal.ink : Pal.haze; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea {
                    id: trm
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (e.dir) { const o = Object.assign({}, app.openDirs); if (o[e.path]) delete o[e.path]; else o[e.path] = true; app.openDirs = o; app.loadTree(); }
                        else if (e.kind === "pic") Sys.open(e.path);
                        else app.openFile(e.path);
                    }
                }
            }
        }
        Bar { flick: treeView }
    }

    // ---- editors ----
    Item {
        id: mid
        anchors.top: findBar.visible ? findBar.bottom : top.bottom
        anchors.bottom: stat.top
        anchors.left: side.right
        anchors.right: parent.right
        Repeater {
            id: editors
            model: tabs
            delegate: Editor {
                required property int index
                required property string path
                required property string text
                anchors.fill: parent
                visible: index === app.at
                file: path
                initial: text
                fontSize: app.fontSize
                wrap: app.wrap
                accent: app.c
            }
        }
        Column {
            visible: tabs.count === 0
            anchors.centerIn: parent
            spacing: 14
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 64; height: 64; radius: 32; color: Pal.tint(app.c, 0.17)
                Ico { anchors.centerIn: parent; name: "code"; size: 30; color: app.c } }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Code"; font.family: Pal.font; font.pixelSize: 24; font.weight: Font.Bold; color: Pal.ink }
            Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
                TextBtn { text: "New file"; icon: "plus"; onClicked: app.newFile() }
                TextBtn { text: "Open folder"; icon: "folderOpen"; main: true; c: app.c; on: "#ffffff"; onClicked: folderDialog.open() } }
        }
    }

    // ---- find and replace ----
    Rectangle {
        id: findBar
        anchors.top: top.bottom
        anchors.left: side.right
        anchors.right: parent.right
        height: visible ? (replacing ? 96 : 52) : 0
        visible: false
        color: Pal.night
        property bool replacing: false
        property bool lineMode: false
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Pal.seam2 }
        function show(rep) { lineMode = false; replacing = rep; visible = true; const s = app.cur ? app.cur.selected() : ""; if (s && s.indexOf("\n") < 0) q.text = s; q.focus_(); }
        function showLine() { lineMode = true; replacing = false; visible = true; q.text = ""; q.focus_(); }
        function hide() { visible = false; if (app.cur) app.cur.focusText(); }
        Find {
            id: q
            x: 10; y: 8
            width: parent.width - 20 - fbtn.width - 8
            height: 36
            c: app.c
            icon: findBar.lineMode ? "right" : "search"
            placeholder: findBar.lineMode ? "Line number" : "Find"
            onAccepted: findBar.lineMode ? (app.cur.goLine(Number(text)), findBar.hide()) : app.cur.findNext(text, false)
            onEscaped: findBar.hide()
            onTextChanged: if (!findBar.lineMode && app.cur) app.cur.highlight(text)
        }
        Row {
            id: fbtn
            anchors.right: parent.right; anchors.rightMargin: 10
            y: 8
            spacing: 3
            Text { visible: !findBar.lineMode; text: app.cur ? app.cur.matchText : ""; font.family: Pal.font; font.pixelSize: 13; color: Pal.haze; anchors.verticalCenter: parent.verticalCenter; rightPadding: 6 }
            Btn { visible: !findBar.lineMode; icon: "left"; rotation: 90; onClicked: app.cur.findNext(q.text, true) }
            Btn { visible: !findBar.lineMode; icon: "right"; rotation: 90; onClicked: app.cur.findNext(q.text, false) }
            Btn { icon: "x"; onClicked: findBar.hide() }
        }
        Find {
            id: r
            visible: findBar.replacing
            x: 10; y: 52
            width: q.width
            height: 36
            c: app.c
            icon: "replace"
            placeholder: "Replace with"
            onAccepted: app.cur.replaceOne(q.text, text)
            onEscaped: findBar.hide()
        }
        Row {
            visible: findBar.replacing
            anchors.right: parent.right; anchors.rightMargin: 10
            y: 52
            spacing: 6
            TextBtn { implicitHeight: 36; text: "Replace"; onClicked: app.cur.replaceOne(q.text, r.text) }
            TextBtn { implicitHeight: 36; text: "All"; onClicked: { const n = app.cur.replaceAll(q.text, r.text); app.toast(n + (n === 1 ? " change" : " changes")); } }
        }
    }

    // ---- status bar ----
    Rectangle {
        id: stat
        anchors.bottom: parent.bottom
        width: parent.width
        height: 30
        color: Pal.hull
        Rectangle { width: parent.width; height: 1; color: Pal.seam2 }
        Row {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 18
            Row { visible: app.branch !== ""; spacing: 6
                Ico { name: "branch"; size: 14; color: Pal.haze; anchors.verticalCenter: parent.verticalCenter }
                Text { text: app.branch; font.family: Pal.font; font.pixelSize: 13; color: Pal.haze } }
            Text { text: app.cur && app.cur.path ? app.cur.path.replace(Sys.home, "~") : "Not saved yet"; font.family: Pal.font; font.pixelSize: 13; color: Pal.ash }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 18
            Text { text: app.cur ? "Line " + app.cur.line + ", column " + app.cur.col : ""; font.family: Pal.font; font.pixelSize: 13; color: Pal.haze }
            Text { text: "Spaces: 4"; font.family: Pal.font; font.pixelSize: 13; color: Pal.haze }
            Text { text: app.cur ? app.langName(app.cur.path) : ""; font.family: Pal.font; font.pixelSize: 13; color: Pal.haze }
        }
    }
    PopMenu { id: menu; parent: app.contentItem; onClosed: if (app.cur) app.cur.focusText() }
    Toast { id: toastBox }
}

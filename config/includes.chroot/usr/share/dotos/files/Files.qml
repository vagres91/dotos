// Files: the Dotos file manager. Laid out like the preview (desktop-preview/files.js), with Dolphin's toolbar and menu.
import QtQuick
import QtQuick.Window
import org.dotos.ui
import org.dotos.kit

Window {
    id: app
    width: 1060
    height: 680
    minimumWidth: 520
    minimumHeight: 360
    visible: true
    color: Pal.night
    title: (cur ? cur.title(cur.path) : "Files") + " — Files"

    readonly property color c: "#2f93d6"
    property bool listMode: Sys.conf("Files", "details", "false") === "true"
    property real iconSize: Number(Sys.conf("Files", "iconSize", "64"))
    property bool places: true
    property bool infoPanel: false
    property bool hidden: false
    property bool selectMode: false
    property string sortBy: "name"
    property string barKind: ""          // "", "filter" or "search"
    property bool singleClick: Sys.conf("Files", "singleClick", "false") === "true"
    property var cutPaths: []
    property var tabs: [newTab(start())]
    property int tabAt: 0
    property int tick: 0                 // bumps when the selection or folder changes, for the status bar
    readonly property var tab: tabs[tabAt]
    readonly property bool split: tabs[tabAt].panes.length > 1
    readonly property var cur: tabs[tabAt].a === 1 && split ? right : left

    onListModeChanged: Sys.setConf("Files", "details", listMode)
    onIconSizeChanged: saveSize.restart()
    Timer { id: saveSize; interval: 600; onTriggered: Sys.setConf("Files", "iconSize", Math.round(app.iconSize)) }

    function start() {
        const a = Sys.args.filter(x => !x.startsWith("-"));
        if (!a.length) return Sys.home;
        let p = a[0].replace(/^file:\/\//, "");
        p = decodeURIComponent(p);
        if (p === "trash:/" || p === "trash:") return "trash:";
        return Sys.isDir(p) ? p : Sys.parent(p);
    }
    function newTab(p) { return { panes: [{ h: [p], i: 0 }], a: 0 }; }
    function saveTab() {
        const t = tabs[tabAt];
        t.panes[0] = left.st;
        if (t.panes.length > 1) t.panes[1] = right.st;
    }
    function showTab(i) {
        saveTab();
        tabAt = i;
        left.st = tabs[i].panes[0];
        if (tabs[i].panes.length > 1) right.st = tabs[i].panes[1];
        paneChanged();
    }
    function addTab(p) { saveTab(); const L = tabs.slice(); L.push(newTab(p || cur.path)); tabs = L; showTab(L.length - 1); }
    function closeTab(i) {
        if (tabs.length === 1) return app.close();
        saveTab();
        const L = tabs.slice(); L.splice(i, 1);
        let n = tabAt; if (i < n || n >= L.length) n = Math.max(0, n - 1);
        tabs = L; tabAt = -1; showTab(n);
    }
    function toggleSplit() {
        saveTab();
        const t = tabs[tabAt];
        if (split) { t.panes = [cur.st]; t.a = 0; left.st = t.panes[0]; }
        else { t.panes = [left.st, { h: [left.path], i: 0 }]; t.a = 1; right.st = t.panes[1]; }
        tabs = tabs.slice();
        paneChanged();
    }
    function use(p) { const t = tabs[tabAt]; const a = p === right ? 1 : 0; if (t.a !== a) { t.a = a; tabs = tabs.slice(); paneChanged(); } }
    function paneChanged() { Qt.callLater(bump); }
    property string statusText: ""
    property var selNow: []
    property string freeNow: ""
    function bump() { tick++; selNow = cur.picked(); freeNow = cur.inTrash ? "" : Sys.space(cur.path).free; statusText = statusLine(); }
    function statusLine() {
                const L = cur.entries, s = cur.picked();
                const n = (k, a) => k ? k + " " + a + (k === 1 ? "" : "s") : "";
                if (s.length === 1) return s[0].name + ", " + (s[0].dir ? "folder" : s[0].sizeText);
                if (s.length) return s.length + " selected";
                const d = L.filter(e => e.dir).length;
                const t = [n(d, "folder"), n(L.length - d, "file")].filter(x => x).join(", ") || "Empty";
                if (cur.inTrash) return t;
                const sp = Sys.space(cur.path);
                return t + (sp.free ? "  ·  " + sp.free + " free" : "");
    }
    function refresh() { left.reload(); if (split) right.reload(); }
    function toast(s) { toastBox.show(s); }
    function forceKeys() { keys.forceActiveFocus(); }
    function menuAt(list, x, y) { menu.openAt(list, x, y); }
    function menuBelow(list, item, alignRight) {
        const p = item.mapToItem(app.contentItem, 0, item.height + 6);
        menu.openAt(list, alignRight ? Math.max(6, p.x + item.width - 260) : p.x, p.y);
    }

    // ---- actions ----
    function make(name, dir) {
        if (cur.inTrash) return;
        const p = Sys.create(cur.path, name, dir);
        if (!p) return toast("Can’t create it here");
        cur.reload(); cur.selectOnly(p); cur.editing = p;
    }
    function rename() { const s = cur.pickedPaths(); if (s.length === 1) cur.editing = s[0]; }
    function trash() {
        const s = cur.pickedPaths(); if (!s.length) return;
        if (cur.inTrash) { Sys.remove(s); toast(s.length === 1 ? "Deleted" : s.length + " items deleted"); }
        else { Sys.trash(s); toast(s.length === 1 ? "Moved to Trash" : s.length + " items moved to Trash"); }
        refresh();
    }
    function restore() { Sys.restore(cur.pickedPaths()); refresh(); }
    function take(cut) {
        const s = cur.pickedPaths(); if (!s.length) return;
        Sys.copyFiles(s);
        cutPaths = cut ? s : [];
    }
    function paste() {
        if (cur.inTrash) return;
        const L = Sys.pasteFiles(); if (!L.length) return;
        const n = cutPaths.length && cutPaths.every(p => L.indexOf(p) >= 0) ? Sys.move(L, cur.path) : Sys.copy(L, cur.path);
        if (cutPaths.length) cutPaths = [];
        if (!n) toast("Nothing was pasted. A folder can’t go inside itself.");
        refresh();
    }
    function undo() { if (Sys.undo()) refresh(); }
    function redo() { if (Sys.redo()) refresh(); }
    function openBar(k) { barKind = barKind === k ? "" : k; findBox.text = ""; if (barKind) findBox.focus_(); else forceKeys(); }
    function closeBar() { barKind = ""; findBox.text = ""; forceKeys(); }
    function newWindow() { Sys.start(["dotos-files", cur.inTrash ? Sys.home : cur.path]); }
    function terminalHere() { Sys.start(["dotos-terminal", "--dir", cur.inTrash ? Sys.home : cur.path]); }
    function openPicked() { const s = cur.picked(); if (s.length) cur.openEntry(s[0]); }
    function extract() { cur.picked().filter(e => e.kind === "zip").forEach(e => { const d = Sys.extract(e.path); if (!d) toast("Couldn’t open " + e.name); }); refresh(); }
    function compress() { const t = Sys.compress(cur.pickedPaths()); if (t) { refresh(); cur.selectOnly(t); } }
    function emptyTrash() { Sys.emptyTrash(); refresh(); toast("Trash is empty"); }

    // ---- menus (same items as the preview) ----
    function createMenu() { const off = { off: cur.inTrash }; return [["folder", "Folder", () => make("New folder", true), "F10", off], ["fileText", "Text file", () => make("New text.txt", false), "", off], ["fileText", "Document", () => make("New document.docx", false), "", off]]; }
    function viewMenu() {
        return [["check", "Select all", () => cur.selectAll(), "Ctrl+A"], ["copy", "Invert selection", () => cur.invert(), "Ctrl+Shift+A"], 0,
            ["grip", "Icons", () => listMode = false, "Ctrl+1", { on: !listMode }], ["list", "Details", () => listMode = true, "Ctrl+2", { on: listMode }], 0,
            ["", "Sort by name", () => sortBy = "name", "", { on: sortBy === "name" }], ["", "Sort by type", () => sortBy = "kind", "", { on: sortBy === "kind" }],
            ["", "Sort by size", () => sortBy = "size", "", { on: sortBy === "size" }], ["", "Sort by date", () => sortBy = "time", "", { on: sortBy === "time" }], 0,
            ["", "Show hidden files", () => hidden = !hidden, "Ctrl+H", { on: hidden }]];
    }
    function panelsMenu() { return [["", "Places", () => places = !places, "F9", { on: places }], ["", "Information", () => infoPanel = !infoPanel, "F11", { on: infoPanel }]]; }
    function moreMenu() {
        const n = !cur.picked().length;
        return [["copy", "Copy", () => take(false), "Ctrl+C", { off: n }], ["scissors", "Cut", () => take(true), "Ctrl+X", { off: n }],
            ["clipboard", "Paste", paste, "Ctrl+V", { off: cur.inTrash }], ["pencil", "Rename", rename, "F2", { off: cur.picked().length !== 1 }],
            ["trash", cur.inTrash ? "Delete" : "Move to Trash", trash, "Del", { off: n }], 0,
            ["home", "Home", () => cur.go(Sys.home), "Alt+Home"], ["trash", "Open Trash", () => cur.go("trash:")]];
    }
    function mainMenu() {
        return [["plus", "Create New", createMenu()], ["wand", "Select Files and Folders", () => { selectMode = !selectMode; if (!selectMode) cur.selectOnly(""); }, "Space", { on: selectMode }],
            ["", "Actions for Current View", viewMenu()], ["undo", "Undo", undo, "Ctrl+Z", { off: !Sys.canUndo }], ["redo", "Redo", redo, "Ctrl+Shift+Z", { off: !Sys.canRedo }],
            ["filter", "Filter...", () => openBar("filter"), "Ctrl+I"], 0,
            ["windowplus", "New Window", newWindow, "Ctrl+N"], ["plus", "New Tab", () => addTab(), "Ctrl+T"], ["terminal", "Open Terminal", terminalHere, "Shift+F4"], 0,
            ["panelside", "Show Panels", panelsMenu()],
            ["settings", "Configure", [["", "Show hidden files", () => hidden = !hidden, "Ctrl+H", { on: hidden }],
                ["", "Double size icons", () => iconSize = iconSize > 90 ? 64 : 112, "", { on: iconSize > 90 }],
                ["", "Open with one click", () => { singleClick = !singleClick; Sys.setConf("Files", "singleClick", singleClick); }, "", { on: singleClick }], 0,
                ["palette", "Dotos look", () => Sys.start(["dotos-settings", "Colors & Themes"])]]],
            ["sparkles", "Help", [["info", "About Dotos", () => Sys.start(["dotos-settings", "About this System"])]]], 0,
            ["more", "More", moreMenu()]];
    }
    function itemMenu() {
        if (cur.inTrash) return [["undo", "Restore", restore], ["trash", "Delete", trash, "Del"]];
        const s = cur.picked(), one = s.length === 1 ? s[0] : null;
        const L = [["external", "Open", openPicked, "Enter"]];
        if (one && one.dir) L.push(["plus", "Open in New Tab", () => addTab(one.path)], ["terminal", "Open Terminal Here", () => Sys.start(["dotos-terminal", "--dir", one.path])]);
        if (one && !one.dir) L.push(["external", "Open With...", [["code", "Code", () => Sys.start(["dotos-code", one.path])],
            ["photos", "Photos", () => Sys.start(["dotos-photos", one.path])], ["fileText", "Pdev", () => Sys.start(["gio", "launch", "/usr/local/share/applications/dotbase-pdev.desktop", one.path])],
            ["layers", "Default app", () => Sys.start(["xdg-open", one.path])]]]);
        L.push(0);
        if (s.some(e => e.kind === "zip")) L.push(["archive", "Extract here", extract]);
        L.push(["archive", "Compress to zip", compress]);
        L.push(0);
        return L.concat(moreMenu().slice(0, 5)).concat([0, ["info", "Properties", () => infoPanel = true, "Alt+Enter"]]);
    }
    function spaceMenu() {
        if (cur.inTrash) return [["trash", "Empty Trash", emptyTrash, "", { off: !cur.entries.length }]];
        return [["plus", "Create New", createMenu()], ["clipboard", "Paste", paste, "Ctrl+V"], 0, ["", "Actions for Current View", viewMenu()],
            ["undo", "Undo", undo, "Ctrl+Z", { off: !Sys.canUndo }], 0, ["terminal", "Open Terminal Here", terminalHere, "Shift+F4"]];
    }

    Connections { target: Sys; function onChanged(p) { app.refresh(); } }

    // ---- keyboard ----
    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: (e) => {
            const c = e.modifiers & Qt.ControlModifier, sh = e.modifiers & Qt.ShiftModifier, alt = e.modifiers & Qt.AltModifier;
            const k = e.key;
            let f = null;
            if (c) f = ({ [Qt.Key_A]: () => sh ? cur.invert() : cur.selectAll(), [Qt.Key_Z]: () => sh ? redo() : undo(), [Qt.Key_Y]: redo,
                [Qt.Key_I]: () => openBar("filter"), [Qt.Key_F]: () => openBar("search"), [Qt.Key_N]: newWindow, [Qt.Key_T]: () => addTab(),
                [Qt.Key_W]: () => closeTab(tabAt), [Qt.Key_C]: () => take(false), [Qt.Key_X]: () => take(true), [Qt.Key_V]: paste,
                [Qt.Key_H]: () => hidden = !hidden, [Qt.Key_1]: () => listMode = false, [Qt.Key_2]: () => listMode = true,
                [Qt.Key_L]: () => crumbs.edit(), [Qt.Key_Plus]: () => iconSize = Math.min(128, iconSize + 12), [Qt.Key_Equal]: () => iconSize = Math.min(128, iconSize + 12),
                [Qt.Key_Minus]: () => iconSize = Math.max(44, iconSize - 12), [Qt.Key_Tab]: () => showTab((tabAt + 1) % tabs.length) })[k];
            else if (alt) f = ({ [Qt.Key_Left]: () => cur.hop(-1), [Qt.Key_Right]: () => cur.hop(1), [Qt.Key_Up]: () => cur.up(), [Qt.Key_Home]: () => cur.go(Sys.home),
                [Qt.Key_Return]: () => infoPanel = !infoPanel })[k];
            else if (sh && k === Qt.Key_F4) f = terminalHere;
            else if (sh && k === Qt.Key_Delete) f = () => { const s = cur.pickedPaths(); if (s.length) { Sys.remove(s); refresh(); toast("Deleted for good"); } };
            else f = ({ [Qt.Key_Space]: () => { selectMode = !selectMode; if (!selectMode) cur.selectOnly(""); }, [Qt.Key_Delete]: trash, [Qt.Key_F2]: rename,
                [Qt.Key_F3]: toggleSplit, [Qt.Key_F5]: refresh, [Qt.Key_F9]: () => places = !places, [Qt.Key_F10]: () => make("New folder", true),
                [Qt.Key_F11]: () => infoPanel = !infoPanel, [Qt.Key_Backspace]: () => cur.hop(-1), [Qt.Key_Return]: openPicked, [Qt.Key_Enter]: openPicked,
                [Qt.Key_Escape]: () => { selectMode = false; cur.selectOnly(""); closeBar(); },
                [Qt.Key_Left]: () => cur.moveCursor(-1), [Qt.Key_Right]: () => cur.moveCursor(1),
                [Qt.Key_Up]: () => cur.moveCursor(listMode ? -1 : -Math.max(1, Math.floor((cur.width - 20) / (iconSize + 50)))),
                [Qt.Key_Down]: () => cur.moveCursor(listMode ? 1 : Math.max(1, Math.floor((cur.width - 20) / (iconSize + 50)))) })[k];
            if (f) { e.accepted = true; f(); }
        }
    }

    // ---- toolbar ----
    Rectangle {
        id: top
        width: parent.width
        height: 49
        color: Pal.hull
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Pal.seam2 }
        Row {
            id: lbtn
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Btn { icon: "left"; enabled_: app.cur.st.i > 0; onClicked: app.cur.hop(-1) }
            Btn { icon: "right"; enabled_: app.cur.st.h[app.cur.st.i + 1] !== undefined; onClicked: app.cur.hop(1) }
            Btn { icon: app.listMode ? "list" : "gridview"; onClicked: app.listMode = !app.listMode }
            Btn { id: viewsBtn; icon: "chevDown"; iconSize: 14; implicitWidth: 22; visible: app.width > 640; onClicked: app.menuBelow(app.viewMenu(), viewsBtn) }
        }
        // the path, as buttons; click the empty part to type a path
        Rectangle {
            id: crumbs
            anchors.left: lbtn.right; anchors.leftMargin: 7
            anchors.right: rbtn.left; anchors.rightMargin: 7
            anchors.verticalCenter: parent.verticalCenter
            height: 36
            radius: 9
            color: Pal.inside
            border.color: typed.visible ? app.c : Pal.seam2
            clip: true
            readonly property var parts: {
                const p = app.cur.path;
                if (p === "trash:") return [["Trash", "trash:"]];
                const out = [];
                let base = "", rest = p;
                if (p === Sys.home || p.indexOf(Sys.home + "/") === 0) { out.push(["Home", Sys.home]); base = Sys.home; rest = p.slice(Sys.home.length); }
                else out.push(["/", "/"]);
                rest.split("/").filter(x => x).forEach(n => { base = (base === "/" ? "" : base) + "/" + n; out.push([n, base]); });
                return out;
            }
            function edit() { typed.text = app.cur.inTrash ? "trash:" : app.cur.path; typed.visible = true; typed.forceActiveFocus(); typed.selectAll(); }
            MouseArea { anchors.fill: parent; onClicked: crumbs.edit() }
            Flickable {
                visible: !typed.visible
                anchors.fill: parent
                anchors.leftMargin: 5; anchors.rightMargin: 5
                contentWidth: crow.width
                flickableDirection: Flickable.HorizontalFlick
                interactive: contentWidth > width
                contentX: Math.max(0, contentWidth - width)
                Row {
                    id: crow
                    height: parent.height
                    spacing: 2
                    Repeater {
                        model: crumbs.parts
                        delegate: Row {
                            required property var modelData
                            required property int index
                            height: crow.height
                            spacing: 2
                            Ico { visible: index > 0; name: "right"; size: 13; color: Pal.ash; anchors.verticalCenter: parent.verticalCenter }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: cr.implicitWidth + 14
                                height: 28
                                radius: 7
                                color: cm.containsMouse ? Pal.seam2 : "transparent"
                                Row {
                                    id: cr
                                    anchors.centerIn: parent
                                    spacing: 7
                                    Ico { visible: index === 0; name: modelData[1] === "trash:" ? "trash" : modelData[1] === "/" ? "disc" : "home"; size: 15; color: Pal.ink; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: modelData[0] === "/" ? "Computer" : modelData[0]; color: Pal.ink; font.family: Pal.font; font.pixelSize: 14
                                        font.weight: index === crumbs.parts.length - 1 ? Font.Bold : Font.Normal; anchors.verticalCenter: parent.verticalCenter }
                                }
                                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: if (modelData[1] !== app.cur.path) app.cur.go(modelData[1]) }
                                DropArea {
                                    anchors.fill: parent; keys: ["dotos-files"]; enabled: modelData[1] !== "trash:"
                                    onDropped: (d) => { Sys.move(d.source.paths, modelData[1]); app.refresh(); }
                                }
                            }
                        }
                    }
                }
            }
            TextInput {
                id: typed
                visible: false
                anchors.fill: parent
                anchors.leftMargin: 12; anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                font.family: Pal.font; font.pixelSize: 14
                color: Pal.ink
                selectionColor: app.c
                clip: true
                onAccepted: {
                    let p = text.trim().replace(/^~/, Sys.home);
                    visible = false;
                    if (p === "trash:" || p === "trash:/") app.cur.go("trash:");
                    else if (Sys.isDir(p)) app.cur.go(p);
                    else app.toast("No folder at " + p);
                    app.forceKeys();
                }
                Keys.onEscapePressed: { visible = false; app.forceKeys(); }
                onActiveFocusChanged: if (!activeFocus) visible = false
            }
        }
        Row {
            id: rbtn
            anchors.right: parent.right; anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Btn { icon: "splitv"; text: app.width > 640 ? "Split" : ""; on: app.split; onClicked: app.toggleSplit() }
            Btn { icon: "search"; on: app.barKind === "search"; onClicked: app.openBar("search") }
            Btn { id: moreBtn; icon: "morecircle"; onClicked: app.menuBelow(app.mainMenu(), moreBtn, true) }
        }
    }

    // ---- tabs ----
    Rectangle {
        id: tabRow
        anchors.top: top.bottom
        width: parent.width
        height: app.tabs.length > 1 ? 39 : 0
        visible: height > 0
        color: Pal.inside
        Row {
            x: 8; y: 5
            spacing: 3
            Repeater {
                model: app.tabs.length
                delegate: Rectangle {
                    required property int index
                    readonly property bool on: index === app.tabAt
                    readonly property var st: on ? app.cur.st : app.tabs[index].panes[app.tabs[index].a]
                    width: Math.min(200, tl.implicitWidth + 50)
                    height: 34
                    radius: 9
                    color: on ? Pal.hull2 : "transparent"
                    Rectangle { visible: parent.on; anchors.bottom: parent.bottom; width: parent.width; height: 9; color: Pal.hull2 }
                    Text { id: tl; x: 14; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 150); elide: Text.ElideRight
                        text: app.cur.title(st.h[st.i]); color: parent.on ? Pal.ink : Pal.haze; font.family: Pal.font; font.pixelSize: 14 }
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onClicked: (m) => m.button === Qt.MiddleButton ? app.closeTab(index) : app.showTab(index) }
                    Btn { anchors.right: parent.right; anchors.rightMargin: 2; anchors.verticalCenter: parent.verticalCenter; implicitWidth: 28; implicitHeight: 28; icon: "x"; iconSize: 13; onClicked: app.closeTab(index) }
                }
            }
        }
    }

    // ---- filter / search bar ----
    Rectangle {
        id: findRow
        anchors.top: tabRow.bottom
        width: parent.width
        height: app.barKind ? 53 : 0
        visible: height > 0
        color: Pal.night
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Pal.seam2 }
        Find {
            id: findBox
            x: 8; y: 8
            width: parent.width - 16 - closeFind.width - 8
            height: 36
            c: app.c
            icon: app.barKind === "filter" ? "filter" : "search"
            placeholder: app.barKind === "filter" ? "Filter this folder" : "Search here and in every folder inside"
            onTextChanged: searchDelay.restart()
            onEscaped: app.closeBar()
            onAccepted: app.forceKeys()
        }
        TextBtn { id: closeFind; anchors.right: parent.right; anchors.rightMargin: 8; y: 8; implicitHeight: 36; text: "Close"; onClicked: app.closeBar() }
        Timer { id: searchDelay; interval: app.barKind === "search" ? 250 : 0; onTriggered: { app.cur.deep = app.barKind === "search"; app.cur.query = findBox.text.trim(); } }
    }
    onBarKindChanged: { if (!barKind) { left.query = ""; right.query = ""; } else { cur.deep = barKind === "search"; } }

    // ---- middle: places, panes, information ----
    Item {
        id: mid
        anchors.top: findRow.bottom
        anchors.bottom: stat.top
        width: parent.width

        Item {
            id: side
            visible: app.places && app.width > 560
            width: visible ? 180 : 0
            height: parent.height
            Flickable {
                id: sideFlick
                anchors.fill: parent
                contentHeight: sideCol.height + 20
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: sideCol
                    x: 8; y: 10
                    width: parent.width - 16
                    spacing: 2
                    Text { text: "Places"; leftPadding: 12; bottomPadding: 6; topPadding: 2; color: Pal.ash; font.family: Pal.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                    Repeater {
                        model: {
                            const L = [["Home", "home", Sys.home], ["Desktop", "monitor", Sys.place("Desktop")], ["Documents", "fileText", Sys.place("Documents")], ["Downloads", "download", Sys.place("Downloads")],
                                       ["Music", "music", Sys.place("Music")], ["Pictures", "photos", Sys.place("Pictures")], ["Videos", "video", Sys.place("Videos")]];
                            return L.filter(x => x[2] === Sys.home || (x[2] !== Sys.home && Sys.isDir(x[2]))).concat([["Trash", "trash", "trash:"]]);
                        }
                        delegate: SideItem {}
                    }
                    Text { visible: disks.count > 0; text: "Disks"; leftPadding: 12; bottomPadding: 6; topPadding: 12; color: Pal.ash; font.family: Pal.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                    Repeater {
                        id: disks
                        model: { app.tick; return Sys.disks().map(d => [d.name, "disc", d.path]); }
                        delegate: SideItem {}
                    }
                    Text { text: "Computer"; leftPadding: 12; bottomPadding: 6; topPadding: 12; color: Pal.ash; font.family: Pal.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                    Repeater { model: [["Dotos", "disc", "/"]]; delegate: SideItem {} }
                }
            }
            Bar { flick: sideFlick }
            component SideItem: Rectangle {
                required property var modelData
                readonly property bool on: app.cur.path === modelData[2]
                width: sideCol.width
                height: 36
                radius: 10
                color: on ? Pal.tint(app.c, 0.17) : (sm.containsMouse || drop.containsDrag ? Pal.seam : "transparent")
                Row {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Ico { name: modelData[1]; size: 18; color: parent.parent.on ? app.c : Pal.haze; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: modelData[0]; color: parent.parent.on ? Pal.ink : Pal.haze; font.family: Pal.font; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: (m) => m.button === Qt.MiddleButton ? app.addTab(modelData[2]) : app.cur.go(modelData[2]) }
                DropArea {
                    id: drop
                    anchors.fill: parent; keys: ["dotos-files"]
                    onDropped: (d) => { if (modelData[2] === "trash:") Sys.trash(d.source.paths); else Sys.move(d.source.paths, modelData[2]); app.refresh(); }
                }
            }
        }

        Row {
            id: panes
            anchors.left: side.right
            anchors.right: info.left
            height: parent.height
            Pane {
                id: left
                app: app
                width: app.split ? panes.width / 2 : panes.width
                height: parent.height
                st: app.tabs[0].panes[0]
                active: app.cur === left
                showPath: app.split
                onActivated: app.use(left)
            }
            Rectangle { visible: app.split; width: 1; height: parent.height; color: Pal.seam2 }
            Pane {
                id: right
                app: app
                visible: app.split
                width: app.split ? panes.width / 2 - 1 : 0
                height: parent.height
                st: ({ h: [Sys.home], i: 0 })
                active: app.cur === right
                showPath: true
                onActivated: app.use(right)
            }
        }

        Rectangle {
            id: info
            anchors.right: parent.right
            visible: app.infoPanel && app.width > 640
            width: visible ? 200 : 0
            height: parent.height
            color: "transparent"
            Rectangle { width: 1; height: parent.height; color: Pal.seam2 }
            readonly property var sel: app.selNow
            readonly property var one: sel.length === 1 ? sel[0] : null
            Column {
                x: 14; y: 22
                width: parent.width - 28
                spacing: 5
                Thumb { anchors.horizontalCenter: parent.horizontalCenter; size: 104; entry: info.one || { dir: true, name: app.cur.title(app.cur.path), kind: "folder" } }
                Item { width: 1; height: 8 }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WrapAnywhere; font.family: Pal.font; font.pixelSize: 16; font.weight: Font.Bold; color: Pal.ink
                    text: info.one ? info.one.name : info.sel.length ? info.sel.length + " selected" : app.cur.title(app.cur.path) }
                Repeater {
                    model: info.one ? [info.one.kindName, info.one.sizeText, info.one.timeText].concat(info.one.from ? ["From " + info.one.from.replace(Sys.home, "~")] : [])
                         : [app.cur.entries.length + " inside"].concat(app.freeNow ? [app.freeNow + " free"] : [])
                    delegate: Text { required property var modelData; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WrapAnywhere; text: modelData; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
                }
            }
        }
    }

    // ---- status bar ----
    Rectangle {
        id: stat
        anchors.bottom: parent.bottom
        width: parent.width
        height: 34
        color: "transparent"
        Rectangle { width: parent.width; height: 1; color: Pal.seam2 }
        Text {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 160
            elide: Text.ElideRight
            font.family: Pal.font; font.pixelSize: 13
            color: Pal.haze
            text: app.statusText
        }
        Range {
            anchors.right: parent.right; anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 110
            from: 44; to: 128
            showValue: false
            value: app.iconSize
            onMoved: (v) => app.iconSize = v
        }
    }

    PopMenu { id: menu; parent: app.contentItem; onClosed: app.forceKeys() }
    Toast { id: toastBox }
}

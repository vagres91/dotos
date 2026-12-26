// One folder view in Files: icons or details, selection, renaming in place. Files.qml can show two side by side (Split).
import QtQuick
import org.dotos.kit

Rectangle {
    id: pane
    property var app                 // the Files window
    property var st: ({ h: [Sys.home], i: 0 })   // history of this pane
    property bool active: true
    property bool showPath: false
    readonly property string path: st.h[st.i]
    readonly property bool inTrash: path === "trash:"
    property var entries: []
    property var sel: ({})
    property string anchorName: ""
    property string editing: ""
    property string query: ""        // filter or search text from the bar
    property bool deep: false        // search in folders inside too
    signal activated()
    color: "transparent"

    function title(p) {
        if (p === "trash:") return "Trash";
        if (p === Sys.home) return "Home";
        return p.split("/").filter(x => x).pop() || "/";
    }
    function sortList(L) {
        const by = app.sortBy;
        return L.sort((a, b) => (b.dir - a.dir) || (by === "kind" ? a.kindName.localeCompare(b.kindName) : 0)
            || (by === "size" ? b.size - a.size : 0) || (by === "time" ? b.time - a.time : 0)
            || a.name.localeCompare(b.name, "tr", { numeric: true, sensitivity: "base" }));
    }
    function reload() {
        let L;
        if (query && deep && !inTrash) L = Sys.search(path, app.hidden, query);
        else {
            L = Sys.list(path, app.hidden);
            if (query) L = L.filter(e => e.name.toLowerCase().indexOf(query.toLowerCase()) >= 0);
        }
        entries = sortList(L);
        const keep = {};
        entries.forEach(e => { if (sel[e.path]) keep[e.path] = true; });
        sel = keep;
        if (active) app.paneChanged();
    }
    onPathChanged: { sel = {}; editing = ""; reload(); if (active) Sys.watchDir(inTrash ? "" : path); }
    Connections { target: app; function onHiddenChanged() { pane.reload(); } function onSortByChanged() { pane.reload(); } }
    onQueryChanged: reload()
    onDeepChanged: reload()

    function go(p) {
        const s = st;
        s.h = s.h.slice(0, s.i + 1).concat([p]);
        s.i++;
        st = Object.assign({}, s);
    }
    function hop(n) { if (st.h[st.i + n] !== undefined) { const s = st; s.i += n; st = Object.assign({}, s); } }
    function up() { if (!inTrash && path !== "/") go(Sys.parent(path)); }

    function picked() { return entries.filter(e => sel[e.path]); }
    function pickedPaths() { return picked().map(e => e.path); }
    function selectOnly(p) { const s = {}; if (p) s[p] = true; sel = s; anchorName = p || ""; app.paneChanged(); }
    function selectAll() { const s = {}; entries.forEach(e => s[e.path] = true); sel = s; app.paneChanged(); }
    function invert() { const s = {}; entries.forEach(e => { if (!sel[e.path]) s[e.path] = true; }); sel = s; app.paneChanged(); }
    function click(e, mods) {
        activated();
        const s = Object.assign({}, sel);
        if (app.selectMode || (mods & Qt.ControlModifier)) { if (s[e.path]) delete s[e.path]; else s[e.path] = true; anchorName = e.path; }
        else if ((mods & Qt.ShiftModifier) && anchorName) {
            const L = entries.map(x => x.path), a = L.indexOf(anchorName), b = L.indexOf(e.path);
            for (let i = Math.min(a, b); i <= Math.max(a, b); i++) if (i >= 0) s[L[i]] = true;
        } else { for (const k in s) delete s[k]; s[e.path] = true; anchorName = e.path; }
        sel = s;
        app.paneChanged();
    }
    function openEntry(e) {
        if (e.dir) go(e.path);
        else if (!inTrash) Sys.open(e.path);
    }
    function moveCursor(step) {
        if (!entries.length) return;
        const L = entries.map(x => x.path);
        let i = L.indexOf(anchorName);
        i = i < 0 ? 0 : Math.max(0, Math.min(L.length - 1, i + step));
        selectOnly(L[i]);
        view.currentIndex = i;
        view.positionViewAtIndex(i, GridView.Contain);
    }

    // path above the pane while split
    Rectangle {
        id: pathRow
        visible: pane.showPath
        width: parent.width
        height: visible ? 30 : 0
        color: "transparent"
        Text {
            x: 12; width: parent.width - 24
            anchors.verticalCenter: parent.verticalCenter
            text: pane.inTrash ? "Trash" : pane.path.replace(Sys.home, "Home")
            elide: Text.ElideMiddle
            font.family: Pal.font; font.pixelSize: 13
            color: pane.active ? Pal.ink : Pal.ash
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: pane.active ? 2 : 1; color: pane.active ? app.c : Pal.seam }
    }

    DropArea {
        anchors.fill: view
        keys: ["dotos-files"]
        enabled: !pane.inTrash
        onDropped: (d) => {
            const L = d.source.paths.filter(p => Sys.parent(p) !== pane.path);
            if (L.length) { (d.modifiers & Qt.ControlModifier) ? Sys.copy(L, pane.path) : Sys.move(L, pane.path); app.refresh(); }
        }
    }
    GridView {
        id: view
        anchors.top: pathRow.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: app.listMode ? 6 : 10
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: pane.entries
        readonly property int cols: app.listMode ? 1 : Math.max(1, Math.floor(width / (app.iconSize + 50)))
        cellWidth: app.listMode ? width : Math.floor(width / cols)
        cellHeight: app.listMode ? 38 : app.iconSize * 0.84 + 66
        currentIndex: -1
        highlightFollowsCurrentItem: false
        TapHandler {
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onTapped: (ev, button) => {
                const p = ev.position;
                if (view.indexAt(p.x + view.contentX, p.y + view.contentY) >= 0) return;
                pane.activated();
                if (!app.selectMode) pane.selectOnly("");
                if (button === Qt.RightButton) { const q = view.mapToItem(app.contentItem, p.x, p.y); app.menuAt(app.spaceMenu(), q.x, q.y); }
            }
        }

        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            readonly property var e: modelData
            readonly property bool on: !!pane.sel[e.path]
            readonly property bool renaming: pane.editing === e.path
            width: view.cellWidth
            height: view.cellHeight

            Rectangle {
                id: box
                anchors.fill: parent
                anchors.margins: app.listMode ? 1 : 2
                radius: 10
                color: cell.on ? Pal.tint(app.c, 0.2) : (hover.containsMouse ? Pal.seam : "transparent")
                border.color: cell.on ? app.c : "transparent"
                opacity: cut.indexOf(cell.e.path) >= 0 ? 0.5 : 1
                readonly property var cut: app.cutPaths
            }
            // tick box in select mode
            Rectangle {
                visible: app.selectMode
                x: app.listMode ? 10 : 8; y: app.listMode ? (parent.height - 18) / 2 : 8
                width: 18; height: 18; radius: 5; z: 2
                color: cell.on ? app.c : Pal.seam3
                Ico { anchors.centerIn: parent; visible: cell.on; name: "check"; size: 13; color: "#ffffff"; stroke: 3 }
            }

            // icon view
            Column {
                visible: !app.listMode
                anchors.horizontalCenter: parent.horizontalCenter
                y: 10
                spacing: 6
                width: parent.width - 12
                Thumb { entry: cell.e; size: app.iconSize; anchors.horizontalCenter: parent.horizontalCenter }
                Text {
                    visible: !cell.renaming
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: cell.e.name
                    wrapMode: Text.WrapAnywhere
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    lineHeight: 1.15
                    font.family: Pal.font; font.pixelSize: 14
                    color: Pal.ink
                }
                Text {
                    visible: !cell.renaming && pane.query !== "" && pane.deep
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: Sys.parent(cell.e.path).replace(Sys.home, "Home")
                    elide: Text.ElideMiddle
                    font.family: Pal.font; font.pixelSize: 12
                    color: Pal.ash
                }
            }
            // details view; narrow panes drop the date, then the type
            readonly property real kindW: width > 560 ? 130 : 0
            readonly property real timeW: width > 700 ? 140 : 0
            readonly property real nameW: Math.max(60, width - (app.selectMode ? 38 : 12) - 28 - 90 - kindW - timeW - 12 * (2 + (kindW ? 1 : 0) + (timeW ? 1 : 0)) - 10)
            Row {
                visible: app.listMode
                x: app.selectMode ? 38 : 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12
                Thumb { entry: cell.e; size: 28; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    visible: !cell.renaming
                    width: cell.nameW
                    anchors.verticalCenter: parent.verticalCenter
                    text: cell.e.name
                    elide: Text.ElideRight
                    font.family: Pal.font; font.pixelSize: 14
                    color: Pal.ink
                }
                Item { visible: cell.renaming; width: cell.nameW; height: 1 }
                Text { visible: cell.kindW > 0; width: cell.kindW; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; font.family: Pal.font; font.pixelSize: 13; color: Pal.ash
                    text: pane.query && pane.deep ? Sys.parent(cell.e.path).replace(Sys.home, "Home") : pane.inTrash ? cell.e.from.replace(Sys.home, "~") : cell.e.kindName }
                Text { width: 90; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; font.family: Pal.font; font.pixelSize: 13; color: Pal.ash; text: cell.e.sizeText }
                Text { visible: cell.timeW > 0; width: cell.timeW; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; font.family: Pal.font; font.pixelSize: 13; color: Pal.ash; text: cell.e.timeText }
            }

            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onClicked: (m) => {
                    if (m.button === Qt.RightButton) {
                        pane.activated();
                        if (!cell.on) pane.selectOnly(cell.e.path);
                        const p = mapToItem(app.contentItem, m.x, m.y);
                        app.menuAt(app.itemMenu(), p.x, p.y);
                    } else if (m.button === Qt.MiddleButton && cell.e.dir) app.addTab(cell.e.path);
                    else if (app.singleClick && !app.selectMode && !(m.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))) { pane.selectOnly(cell.e.path); pane.openEntry(cell.e); }
                    else pane.click(cell.e, m.modifiers);
                }
                onDoubleClicked: (m) => { if (m.button === Qt.LeftButton && !app.selectMode && !app.singleClick) pane.openEntry(cell.e); }
                drag.target: dragItem
                onPressed: (m) => { if (m.button === Qt.LeftButton) { dragItem.x = 0; dragItem.y = 0; } }
                onReleased: { if (dragItem.Drag.active) dragItem.Drag.drop(); dragItem.x = 0; dragItem.y = 0; }
            }
            // dragging files to a folder, to the other pane or to Places
            Item {
                id: dragItem
                width: 1; height: 1
                Drag.active: hover.drag.active
                Drag.keys: ["dotos-files"]
                Drag.hotSpot: Qt.point(0, 0)
                onXChanged: if (Drag.active && !cell.on) pane.selectOnly(cell.e.path)
                property var paths: pane.pickedPaths().length && cell.on ? pane.pickedPaths() : [cell.e.path]
                Drag.mimeData: ({ "text/plain": paths.join("\n") })
                Rectangle {
                    visible: dragItem.Drag.active
                    x: 8; y: 8
                    width: dlab.implicitWidth + 24; height: 32; radius: 16
                    color: app.c
                    Text { id: dlab; anchors.centerIn: parent; text: dragItem.paths.length === 1 ? cell.e.name : dragItem.paths.length + " items"; color: "#ffffff"; font.family: Pal.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                }
            }
            DropArea {
                anchors.fill: parent
                enabled: cell.e.dir && !pane.inTrash
                keys: ["dotos-files"]
                onEntered: (d) => box.border.color = app.c
                onExited: box.border.color = Qt.binding(() => cell.on ? app.c : "transparent")
                onDropped: (d) => {
                    box.border.color = Qt.binding(() => cell.on ? app.c : "transparent");
                    const L = d.source.paths.filter(p => p !== cell.e.path);
                    if (L.length) { (d.modifiers & Qt.ControlModifier) ? Sys.copy(L, cell.e.path) : Sys.move(L, cell.e.path); app.refresh(); }
                }
            }

            // renaming in place
            Rectangle {
                visible: cell.renaming
                x: app.listMode ? (app.selectMode ? 38 : 12) + 40 : 6
                y: app.listMode ? (parent.height - height) / 2 : app.iconSize * 0.84 + 14
                width: app.listMode ? Math.min(360, parent.width - x - 20) : parent.width - 12
                height: 28
                radius: 6
                color: Pal.inside
                border.color: app.c
                TextInput {
                    id: ren
                    anchors.fill: parent
                    anchors.leftMargin: 6; anchors.rightMargin: 6
                    verticalAlignment: TextInput.AlignVCenter
                    horizontalAlignment: app.listMode ? TextInput.AlignLeft : TextInput.AlignHCenter
                    font.family: Pal.font; font.pixelSize: 14
                    color: Pal.ink
                    selectionColor: app.c
                    clip: true
                    property bool live: false
                    function finish(ok) {
                        if (!live) return;
                        live = false;
                        const old = cell.e.path;
                        pane.editing = "";
                        if (ok && text.trim() && text !== cell.e.name) {
                            const n = Sys.rename(old, text);
                            if (n) { pane.reload(); pane.selectOnly(n); }
                            else app.toast("Couldn’t rename " + cell.e.name);
                        }
                        app.forceKeys();
                    }
                    Keys.onReturnPressed: finish(true)
                    Keys.onEnterPressed: finish(true)
                    Keys.onEscapePressed: finish(false)
                    onActiveFocusChanged: if (!activeFocus) finish(true)
                }
            }
            onRenamingChanged: if (renaming) {
                ren.text = e.name;
                ren.live = true;
                ren.forceActiveFocus();
                const dot = e.dir ? -1 : e.name.lastIndexOf(".");
                ren.select(0, dot > 0 ? dot : e.name.length);
            }
        }

    }
    Bar { flick: view }

    Text {
        visible: pane.entries.length === 0
        anchors.centerIn: view
        text: pane.query ? "Nothing matches “" + pane.query + "”." : pane.inTrash ? "Trash is empty." : "This folder is empty."
        font.family: Pal.font; font.pixelSize: 15
        color: Pal.haze
    }
}

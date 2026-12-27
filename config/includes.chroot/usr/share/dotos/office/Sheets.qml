// Sheets: the Dotos spreadsheet. Cells, formulas (=SUM(A1:A9) ...), Excel (.xlsx) and CSV files.
import QtQuick
import QtQuick.Window
import QtQuick.Dialogs
import org.dotos.kit
import "Calc.js" as Calc

Window {
    id: app
    width: 1120
    height: 740
    minimumWidth: 560
    minimumHeight: 380
    visible: true
    color: Pal.night
    title: (dirty ? "● " : "") + (path ? path.split("/").pop() : "Untitled") + " — Sheets"

    readonly property color c: "#1fbf8f"
    readonly property int rows: Math.max(100, maxRow + 30)
    readonly property int cols: Math.max(26, maxCol + 6)
    readonly property real cw: 112
    readonly property real ch: 30
    readonly property real hw: 52      // row number column
    property string path: ""
    property var cells: ({})           // "A1" -> what was typed
    property var bold: ({})
    property int maxRow: 0
    property int maxCol: 0
    property int r: 0
    property int col: 0
    property int r2: 0                 // the other corner of the picked range
    property int c2: 0
    property bool editing: false
    property bool dirty: false
    property var undoList: []
    readonly property string curKey: Calc.key(r, col)

    function raw(k) { return cells[k] === undefined ? "" : String(cells[k]); }
    function shown(k) { return Calc.show(Calc.value(cells, k)); }
    function setCell(k, v, noUndo) {
        if (raw(k) === v) return;
        if (!noUndo) undoList = undoList.concat([[k, raw(k)]]).slice(-200);
        const o = Object.assign({}, cells);
        if (v === "") delete o[k]; else o[k] = v;
        cells = o;
        const p = Calc.parseKey(k);
        if (v !== "") { maxRow = Math.max(maxRow, p.r); maxCol = Math.max(maxCol, p.c); }
        dirty = true;
    }
    function undo() { if (!undoList.length) return; const u = undoList[undoList.length - 1]; undoList = undoList.slice(0, -1); setCell(u[0], u[1], true); }
    function go(nr, nc, extend) {
        r = Math.max(0, Math.min(rows - 1, nr)); col = Math.max(0, Math.min(cols - 1, nc));
        if (!extend) { r2 = r; c2 = col; }
        const x = hw + col * cw, y = ch + r * ch;
        if (x - hw < grid.contentX) grid.contentX = x - hw;
        else if (x + cw > grid.contentX + grid.width) grid.contentX = x + cw - grid.width;
        if (y - ch < grid.contentY) grid.contentY = y - ch;
        else if (y + ch > grid.contentY + grid.height) grid.contentY = y + ch - grid.height;
    }
    function inRange(rr, cc) { return rr >= Math.min(r, r2) && rr <= Math.max(r, r2) && cc >= Math.min(col, c2) && cc <= Math.max(col, c2); }
    function startEdit(text) { editing = true; cellEdit.text = text === undefined ? raw(curKey) : text; cellEdit.forceActiveFocus(); cellEdit.cursorPosition = cellEdit.text.length; }
    function commit(dr, dc) { if (editing) { setCell(curKey, cellEdit.text); editing = false; } keys.forceActiveFocus(); go(r + (dr || 0), col + (dc || 0)); }
    function clearRange() {
        for (let i = Math.min(r, r2); i <= Math.max(r, r2); i++)
            for (let j = Math.min(col, c2); j <= Math.max(col, c2); j++) setCell(Calc.key(i, j), "");
    }
    function copyRange() {
        const L = [];
        for (let i = Math.min(r, r2); i <= Math.max(r, r2); i++) {
            const row = [];
            for (let j = Math.min(col, c2); j <= Math.max(col, c2); j++) row.push(shown(Calc.key(i, j)));
            L.push(row.join("\t"));
        }
        Sys.copyText(L.join("\n"));
    }
    function paste() {
        const t = Sys.pasteText();
        if (!t) return;
        t.replace(/\r/g, "").replace(/\n$/, "").split("\n").forEach((line, i) => line.split("\t").forEach((v, j) => setCell(Calc.key(r + i, col + j), v)));
    }
    function sumRange() {
        let s = 0, n = 0;
        for (let i = Math.min(r, r2); i <= Math.max(r, r2); i++)
            for (let j = Math.min(col, c2); j <= Math.max(col, c2); j++) { const v = Calc.value(cells, Calc.key(i, j)); if (typeof v === "number") { s += v; n++; } }
        return n > 1 ? "Sum " + Calc.show(Math.round(s * 1e10) / 1e10) + "   ·   Average " + Calc.show(Math.round(s / n * 1e6) / 1e6) + "   ·   " + n + " numbers" : "";
    }
    function autoSum() {
        // =SUM of the numbers above the cell
        let top = r - 1;
        while (top >= 0 && typeof Calc.value(cells, Calc.key(top, col)) === "number") top--;
        if (top < r - 1) setCell(curKey, "=SUM(" + Calc.key(top + 1, col) + ":" + Calc.key(r - 1, col) + ")");
        else toast.show("Put numbers above this cell first");
    }
    function toggleBold() { const o = Object.assign({}, bold); for (let i = Math.min(r, r2); i <= Math.max(r, r2); i++) for (let j = Math.min(col, c2); j <= Math.max(col, c2); j++) { const k = Calc.key(i, j); if (o[k]) delete o[k]; else o[k] = true; } bold = o; }

    function load(p) {
        const L = Sys.openSheet(p), o = {};
        let mr = 0, mc = 0;
        L.forEach((row, i) => row.forEach((v, j) => { if (v !== "") { o[Calc.key(i, j)] = v; mr = Math.max(mr, i); mc = Math.max(mc, j); } }));
        cells = o; bold = ({}); maxRow = mr; maxCol = mc; path = p; dirty = false; undoList = []; go(0, 0);
    }
    function save(as) {
        if (!path || as || !/\.(xlsx|csv)$/i.test(path)) { saveDialog.open(); return; }
        const out = [];
        for (let i = 0; i <= maxRow; i++) { const row = []; for (let j = 0; j <= maxCol; j++) row.push(raw(Calc.key(i, j))); out.push(row); }
        if (Sys.saveSheet(path, out)) { dirty = false; toast.show("Saved " + path.split("/").pop()); } else toast.show("Couldn’t save here. Try another folder.");
    }
    function newSheet() { cells = ({}); bold = ({}); maxRow = 0; maxCol = 0; path = ""; dirty = false; undoList = []; go(0, 0); }

    FileDialog { id: openDialog; title: "Open a sheet"; nameFilters: ["Sheets (*.xlsx *.csv)", "All files (*)"]
        onAccepted: app.load(decodeURIComponent(selectedFile.toString().replace("file://", ""))) }
    FileDialog { id: saveDialog; title: "Save the sheet"; fileMode: FileDialog.SaveFile; defaultSuffix: "xlsx"; nameFilters: ["Excel (*.xlsx)", "CSV (*.csv)"]
        onAccepted: { app.path = decodeURIComponent(selectedFile.toString().replace("file://", "")); app.save(false); } }

    Component.onCompleted: { const a = Sys.args.filter(x => !x.startsWith("-"))[0]; if (a) load(a); keys.forceActiveFocus(); }
    Shortcut { sequence: "Ctrl+N"; onActivated: app.newSheet() }
    Shortcut { sequence: "Ctrl+O"; onActivated: openDialog.open() }
    Shortcut { sequence: "Ctrl+S"; onActivated: app.save(false) }
    Shortcut { sequence: "Ctrl+Shift+S"; onActivated: app.save(true) }

    AppTop {
        id: top
        icon: "sheet"; name: "Sheets"; c: app.c
        file: app.path ? app.path.split("/").pop() : ""
        dirty: app.dirty
        actions: [ TextBtn { text: "Save"; icon: "save"; main: true; c: app.c; on: "#04211a"; onClicked: app.save(false) } ]
        Btn { icon: "plus"; onClicked: app.newSheet() }
        Btn { icon: "folderOpen"; onClicked: openDialog.open() }
        Sep {}
        Btn { icon: "undo"; enabled_: app.undoList.length > 0; onClicked: app.undo() }
        Btn { icon: "copy"; onClicked: app.copyRange() }
        Btn { icon: "clipboard"; onClicked: app.paste() }
        Sep {}
        Btn { icon: "bold"; on: !!app.bold[app.curKey]; onClicked: app.toggleBold() }
        Btn { icon: "sigma"; text: "Sum"; onClicked: app.autoSum() }
        Btn { icon: "trash"; onClicked: app.clearRange() }
    }

    // the formula bar: the cell's name and what is typed in it
    Rectangle {
        id: fbar
        anchors.top: top.bottom
        width: parent.width
        height: 46
        color: "transparent"
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Pal.seam }
        Rectangle {
            id: nameBox
            x: 12; anchors.verticalCenter: parent.verticalCenter
            width: 76; height: 32; radius: 9; color: Pal.inside; border.color: Pal.seam2
            Text { anchors.centerIn: parent; text: app.curKey; font.family: Pal.font; font.pixelSize: 14; font.weight: Font.DemiBold; color: Pal.ink }
        }
        Text { id: fx; anchors.left: nameBox.right; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: "fx"; font.family: Pal.font; font.italic: true; font.pixelSize: 15; color: Pal.haze }
        Rectangle {
            anchors.left: fx.right; anchors.leftMargin: 10; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
            height: 32; radius: 9; color: Pal.inside; border.color: formula.activeFocus ? app.c : Pal.seam2
            TextInput {
                id: formula
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                font.family: Pal.font; font.pixelSize: 14; color: Pal.ink; clip: true
                selectionColor: app.c
                text: app.editing ? cellEdit.text : app.raw(app.curKey)
                onTextEdited: { if (!app.editing) { app.editing = true; } cellEdit.text = text; }
                onAccepted: app.commit(1, 0)
                Keys.onEscapePressed: { app.editing = false; keys.forceActiveFocus(); }
            }
        }
    }

    // ---- the grid: only the cells you can see are made ----
    Item {
        id: keys
        anchors.top: fbar.bottom
        anchors.bottom: status.top
        width: parent.width
        focus: true
        clip: true
        Keys.onPressed: (e) => {
            const shift = e.modifiers & Qt.ShiftModifier, ctrl = e.modifiers & Qt.ControlModifier;
            const er = shift ? app.r2 : app.r, ec = shift ? app.c2 : app.col;
            if (e.key === Qt.Key_Up) { if (shift) app.r2 = Math.max(0, app.r2 - 1); else app.go(app.r - 1, app.col); }
            else if (e.key === Qt.Key_Down) { if (shift) app.r2 = Math.min(app.rows - 1, app.r2 + 1); else app.go(app.r + 1, app.col); }
            else if (e.key === Qt.Key_Left) { if (shift) app.c2 = Math.max(0, app.c2 - 1); else app.go(app.r, app.col - 1); }
            else if (e.key === Qt.Key_Right) { if (shift) app.c2 = Math.min(app.cols - 1, app.c2 + 1); else app.go(app.r, app.col + 1); }
            else if (e.key === Qt.Key_Tab) app.go(app.r, app.col + 1);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) app.go(app.r + 1, app.col);
            else if (e.key === Qt.Key_F2) app.startEdit();
            else if (e.key === Qt.Key_Delete || e.key === Qt.Key_Backspace) app.clearRange();
            else if (ctrl && e.key === Qt.Key_C) app.copyRange();
            else if (ctrl && e.key === Qt.Key_V) app.paste();
            else if (ctrl && e.key === Qt.Key_Z) app.undo();
            else if (ctrl && e.key === Qt.Key_B) app.toggleBold();
            else if (ctrl && e.key === Qt.Key_A) { app.r = 0; app.col = 0; app.r2 = app.maxRow; app.c2 = app.maxCol; }
            else if (!ctrl && e.text && e.text.length === 1 && e.text >= " ") app.startEdit(e.text);
            else return;
            e.accepted = true;
        }
        Flickable {
            id: grid
            anchors.fill: parent
            contentWidth: app.hw + app.cols * app.cw
            contentHeight: app.ch + app.rows * app.ch
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            readonly property int r0: Math.max(0, Math.floor(contentY / app.ch) - 1)
            readonly property int c0: Math.max(0, Math.floor(contentX / app.cw) - 1)
            readonly property int nr: Math.max(0, Math.ceil(height / app.ch) + 2)
            readonly property int nc: Math.max(0, Math.ceil(width / app.cw) + 2)
            Repeater {
                model: grid.nr * grid.nc
                delegate: Rectangle {
                    id: cell
                    required property int index
                    readonly property int rr: grid.r0 + Math.floor(index / grid.nc)
                    readonly property int cc: grid.c0 + index % grid.nc
                    readonly property string k: Calc.key(rr, cc)
                    readonly property var v: { app.cells; return Calc.value(app.cells, k); }
                    readonly property bool picked: app.inRange(rr, cc)
                    visible: rr < app.rows && cc < app.cols
                    x: app.hw + cc * app.cw
                    y: app.ch + rr * app.ch
                    width: app.cw; height: app.ch
                    color: picked && !(rr === app.r && cc === app.col) ? Pal.tint(app.c, 0.12) : "transparent"
                    border.color: Pal.seam
                    Text {
                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: typeof cell.v === "number" ? Text.AlignRight : Text.AlignLeft
                        elide: Text.ElideRight
                        text: Calc.show(cell.v)
                        font.family: Pal.font; font.pixelSize: 14; font.bold: !!app.bold[cell.k]
                        color: String(cell.v)[0] === "#" ? "#e5482f" : Pal.ink
                    }
                    MouseArea {
                        anchors.fill: parent
                        onPressed: (m) => { if (app.editing) app.commit(0, 0); if (m.modifiers & Qt.ShiftModifier) { app.r2 = cell.rr; app.c2 = cell.cc; } else app.go(cell.rr, cell.cc); keys.forceActiveFocus(); }
                        onPositionChanged: (m) => { if (pressed) { const p = mapToItem(grid.contentItem, m.x, m.y); app.r2 = Math.max(0, Math.floor((p.y - app.ch) / app.ch)); app.c2 = Math.max(0, Math.floor((p.x - app.hw) / app.cw)); } }
                        onDoubleClicked: app.startEdit()
                    }
                }
            }
            // the picked cell, with its editor
            Rectangle {
                x: app.hw + app.col * app.cw - 1
                y: app.ch + app.r * app.ch - 1
                width: app.cw + 2; height: app.ch + 2
                color: app.editing ? Pal.hull3 : "transparent"
                border.color: app.c; border.width: 2
                z: 5
                TextInput {
                    id: cellEdit
                    visible: app.editing
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Pal.font; font.pixelSize: 14; color: Pal.ink; clip: true
                    selectionColor: app.c
                    Keys.onReturnPressed: app.commit(1, 0)
                    Keys.onEnterPressed: app.commit(1, 0)
                    Keys.onTabPressed: app.commit(0, 1)
                    Keys.onEscapePressed: { app.editing = false; keys.forceActiveFocus(); }
                }
            }
            // column letters, on top while scrolling
            Item {
                y: grid.contentY; z: 8
                width: grid.contentWidth; height: app.ch
                Rectangle { anchors.fill: parent; color: Pal.hull }
                Repeater {
                    model: grid.nc
                    delegate: Rectangle {
                        required property int index
                        readonly property int cc: grid.c0 + index
                        visible: cc < app.cols
                        x: app.hw + cc * app.cw; width: app.cw; height: app.ch
                        color: cc >= Math.min(app.col, app.c2) && cc <= Math.max(app.col, app.c2) ? Pal.tint(app.c, 0.16) : "transparent"
                        border.color: Pal.seam
                        Text { anchors.centerIn: parent; text: Calc.colName(parent.cc); font.family: Pal.font; font.pixelSize: 13; font.weight: Font.DemiBold; color: Pal.haze }
                        MouseArea { anchors.fill: parent; onClicked: { app.go(0, parent.cc); app.r2 = app.maxRow; keys.forceActiveFocus(); } }
                    }
                }
            }
            // row numbers
            Item {
                x: grid.contentX; z: 9
                width: app.hw; height: grid.contentHeight
                Rectangle { anchors.fill: parent; color: Pal.hull }
                Repeater {
                    model: grid.nr
                    delegate: Rectangle {
                        required property int index
                        readonly property int rr: grid.r0 + index
                        visible: rr < app.rows
                        y: app.ch + rr * app.ch; width: app.hw; height: app.ch
                        color: rr >= Math.min(app.r, app.r2) && rr <= Math.max(app.r, app.r2) ? Pal.tint(app.c, 0.16) : "transparent"
                        border.color: Pal.seam
                        Text { anchors.centerIn: parent; text: parent.rr + 1; font.family: Pal.font; font.pixelSize: 13; color: Pal.haze }
                        MouseArea { anchors.fill: parent; onClicked: { app.go(parent.rr, 0); app.c2 = app.maxCol; keys.forceActiveFocus(); } }
                    }
                }
                Rectangle { x: 0; y: grid.contentY; width: app.hw; height: app.ch; color: Pal.hull; border.color: Pal.seam }
            }
        }
        Bar { flick: grid }
    }

    Rectangle {
        id: status
        anchors.bottom: parent.bottom
        width: parent.width
        height: 30
        color: "transparent"
        Rectangle { width: parent.width; height: 1; color: Pal.seam }
        Text { x: 16; anchors.verticalCenter: parent.verticalCenter; text: { app.cells; return app.sumRange() || "Type in a cell. Start with = for a formula, like =SUM(A1:A5)"; }
            font.family: Pal.font; font.pixelSize: 13; color: Pal.haze }
    }
    Toast { id: toast }
}

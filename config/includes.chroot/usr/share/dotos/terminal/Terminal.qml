// Terminal: tabs of real shells in the Dotos look (the preview's .term: monospace, 16 px padding, no clutter)
import QtQuick
import QtQuick.Window
import org.dotos.ui
import org.dotos.kit
import org.dotos.term

Window {
    id: app
    width: 860
    height: 540
    minimumWidth: 360
    minimumHeight: 220
    visible: true
    color: Pal.night
    title: (cur ? cur.title : "Terminal") + " — Terminal"

    readonly property color c: "#1fbf8f"
    property real fontSize: Number(Sys.conf("Terminal", "fontSize", "14"))
    property int at: 0
    readonly property var cur: views.count > at ? views.itemAt(at).term : null
    onFontSizeChanged: Sys.setConf("Terminal", "fontSize", fontSize)

    ListModel { id: tabs }
    function arg(name) { const i = Sys.args.indexOf(name); return i >= 0 && i + 1 < Sys.args.length ? Sys.args[i + 1] : ""; }
    function startDir() {
        const d = arg("--dir") || arg("--workdir");
        return d || Sys.home;
    }
    function startCmd() { const i = Sys.args.indexOf("-e"); return i >= 0 ? Sys.args.slice(i + 1).join(" ") : ""; }
    function addTab(dir, cmd) { tabs.append({ dir: dir || (cur ? cur.cwd : Sys.home), cmd: cmd || "" }); at = tabs.count - 1; }
    function closeTab(i) {
        const v = views.itemAt(i);
        if (v) v.term.kill();
        tabs.remove(i);
        if (!tabs.count) return Qt.quit();
        if (i < at || at >= tabs.count) at = Math.max(0, at - 1);
        focusCur();
    }
    function focusCur() { Qt.callLater(() => { if (cur) cur.forceActiveFocus(); }); }
    function banner() {
        const e = "\x1b[", r = e + "0m";
        const dots = ["1fbf8f", "2f93d6", "ff5b37", "8b4af0", "19c0e6", "5d67ee", "6a2ae0", "e5242f", "f2b01e", "e2449a"]
            .map(h => e + "38;2;" + parseInt(h.slice(0, 2), 16) + ";" + parseInt(h.slice(2, 4), 16) + ";" + parseInt(h.slice(4), 16) + "m●").join(" ");
        const os = Sys.run(["sh", "-c", ". /etc/os-release 2>/dev/null; echo \"$PRETTY_NAME\""]).trim() || "Dotos";
        return "\n  " + e + "1m" + Sys.user + "@dotos" + r + "\n  " + e + "2mSystem:" + r + " " + os + "\n  " + e + "2mDesktop:" + r + " Dotos Desktop\n  "
            + e + "2mFont:" + r + " DM Sans\n  " + dots + r + "\n\n";
    }
    Component.onCompleted: addTab(startDir(), startCmd())

    function menuList() {
        const t = cur;
        return [["plus", "New Tab", () => addTab(), "Ctrl+Shift+T"], ["windowplus", "New Window", () => Sys.start(["dotos-terminal", "--dir", t ? t.cwd : Sys.home]), "Ctrl+Shift+N"], 0,
            ["copy", "Copy", () => t.copy(), "Ctrl+Shift+C", { off: !t || !t.hasSelection }], ["clipboard", "Paste", () => t.paste(Sys.pasteText()), "Ctrl+Shift+V"],
            ["check", "Select all", () => t.selectAll(), "Ctrl+Shift+A"], ["trash", "Clear", () => t.clear(), "Ctrl+Shift+K"], 0,
            ["zoomIn", "Bigger text", () => fontSize = Math.min(32, fontSize + 1), "Ctrl++"], ["zoomOut", "Smaller text", () => fontSize = Math.max(8, fontSize - 1), "Ctrl+-"],
            ["", "Normal size", () => fontSize = 14, "Ctrl+0"], 0,
            ["folder", "Open Files here", () => Sys.start(["dotos-files", t ? t.cwd : Sys.home])], ["palette", "Dotos look", () => Sys.start(["dotos-settings", "Colors & Themes"])], 0,
            ["x", "Close tab", () => closeTab(at), "Ctrl+Shift+W"]];
    }

    Shortcut { sequence: "Ctrl+Shift+T"; onActivated: app.addTab() }
    Shortcut { sequence: "Ctrl+Shift+W"; onActivated: app.closeTab(app.at) }
    Shortcut { sequence: "Ctrl+Shift+N"; onActivated: Sys.start(["dotos-terminal", "--dir", app.cur ? app.cur.cwd : Sys.home]) }
    Shortcut { sequence: "Ctrl+Shift+C"; onActivated: if (app.cur) app.cur.copy() }
    Shortcut { sequence: "Ctrl+Shift+V"; onActivated: if (app.cur) app.cur.paste(Sys.pasteText()) }
    Shortcut { sequence: "Shift+Insert"; onActivated: if (app.cur) app.cur.paste(Sys.pasteText()) }
    Shortcut { sequence: "Ctrl+Shift+A"; onActivated: if (app.cur) app.cur.selectAll() }
    Shortcut { sequence: "Ctrl+Shift+K"; onActivated: if (app.cur) app.cur.clear() }
    Shortcut { sequences: ["Ctrl++", "Ctrl+="]; onActivated: app.fontSize = Math.min(32, app.fontSize + 1) }
    Shortcut { sequence: "Ctrl+-"; onActivated: app.fontSize = Math.max(8, app.fontSize - 1) }
    Shortcut { sequence: "Ctrl+0"; onActivated: app.fontSize = 14 }
    Shortcut { sequence: "Ctrl+PgDown"; onActivated: { app.at = (app.at + 1) % tabs.count; app.focusCur(); } }
    Shortcut { sequence: "Ctrl+PgUp"; onActivated: { app.at = (app.at + tabs.count - 1) % tabs.count; app.focusCur(); } }

    // tabs, only when there is more than one
    Rectangle {
        id: tabBar
        width: parent.width
        height: tabs.count > 1 ? 42 : 0
        visible: height > 0
        color: Pal.inside
        Row {
            x: 8; y: 6
            spacing: 4
            Repeater {
                model: tabs
                delegate: Rectangle {
                    required property int index
                    readonly property bool on: index === app.at
                    readonly property var t: views.count > index && views.itemAt(index) ? views.itemAt(index).term : null
                    width: Math.min(200, lab.implicitWidth + 64)
                    height: 32
                    radius: 10
                    color: on ? Pal.hull2 : (tm.containsMouse ? Pal.seam : "transparent")
                    Ico { id: ti; x: 12; anchors.verticalCenter: parent.verticalCenter; name: "terminal"; size: 14; color: parent.on ? app.c : Pal.haze }
                    Text { id: lab; anchors.left: ti.right; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 120); elide: Text.ElideRight
                        text: parent.t ? parent.t.title : "Terminal"; color: parent.on ? Pal.ink : Pal.haze; font.family: Pal.font; font.pixelSize: 14 }
                    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onClicked: (m) => { if (m.button === Qt.MiddleButton) app.closeTab(index); else { app.at = index; app.focusCur(); } } }
                    Btn { anchors.right: parent.right; anchors.rightMargin: 2; anchors.verticalCenter: parent.verticalCenter; implicitWidth: 26; implicitHeight: 26; icon: "x"; iconSize: 12; onClicked: app.closeTab(index) }
                }
            }
            Btn { implicitWidth: 32; implicitHeight: 32; icon: "plus"; iconSize: 15; iconColor: Pal.haze; onClicked: app.addTab() }
        }
    }

    Item {
        anchors.top: tabBar.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        Repeater {
            id: views
            model: tabs
            delegate: Item {
                required property int index
                required property string dir
                required property string cmd
                property alias term: tv
                anchors.fill: parent
                visible: index === app.at
                TermView {
                    id: tv
                    x: 16; y: 12
                    width: parent.width - 28
                    height: parent.height - 20
                    light: Pal.light
                    fontSize: app.fontSize
                    focus: parent.visible
                    Component.onCompleted: { tv.dir = dir; tv.command = cmd; tv.start(index === 0 && !cmd ? app.banner() : ""); if (index === app.at) forceActiveFocus(); }
                    onFinished: app.closeTab(index)
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton
                    onClicked: (m) => { const p = mapToItem(app.contentItem, m.x, m.y); menu.openAt(app.menuList(), p.x, p.y); }
                }
                Rectangle {
                    visible: tv.scrolledBack
                    anchors.right: parent.right; anchors.rightMargin: 16
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 14
                    width: 36; height: 36; radius: 18
                    color: Pal.hull3
                    border.color: Pal.seam3
                    Ico { anchors.centerIn: parent; name: "chevDown"; size: 18; color: Pal.ink }
                    MouseArea { anchors.fill: parent; onClicked: { tv.scrollBy(-100000); tv.forceActiveFocus(); } }
                }
            }
        }
    }
    PopMenu { id: menu; parent: app.contentItem; onClosed: app.focusCur() }
}

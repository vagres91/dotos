// Surf (test version): side tabs, a round address bar and the "Surf." new tab page, like the preview.
// vagres is writing the real Surf (db-surf); this one stands in until then.
import QtQuick
import QtQuick.Window
import QtWebEngine
import org.dotos.ui

Window {
    id: win
    width: 1180
    height: 760
    visible: true
    color: Theme.hull
    title: current && current.url ? (current.title || current.url) + " - Surf" : "Surf"

    readonly property color c: "#1fbf8f"
    property bool side: true
    property int cur: 0
    readonly property var current: views.count > cur ? views.itemAt(cur) : null

    ListModel { id: tabs; ListElement { start: "" } }

    function fix(text) {
        const t = text.trim();
        if (!t) return "";
        if (/^[a-z]+:\/\//i.test(t)) return t;
        if (/^\S+\.[a-z]{2,}(\/\S*)?$/i.test(t)) return "https://" + t;
        return "https://duckduckgo.com/?q=" + encodeURIComponent(t);
    }
    function visit(text) { const u = fix(text); if (u && current) current.go(u); }
    function newTab(u) { tabs.append({ start: u || "" }); cur = tabs.count - 1; if (!u) Qt.callLater(() => home.focusSearch()); }
    function closeTab(i) {
        tabs.remove(i);
        if (!tabs.count) tabs.append({ start: "" });
        if (i < cur || cur >= tabs.count) cur = Math.max(0, cur - 1);
    }

    Shortcut { sequences: [StandardKey.AddTab]; onActivated: win.newTab("") }
    Shortcut { sequences: [StandardKey.Close]; onActivated: win.closeTab(win.cur) }
    Shortcut { sequence: "Ctrl+L"; onActivated: { address.forceActiveFocus(); address.selectAll(); } }
    Shortcut { sequences: [StandardKey.Refresh]; onActivated: if (win.current) win.current.view.reload() }

    // Navigation bar
    Rectangle {
        id: nav
        width: parent.width
        height: 50
        color: Theme.hull2
        Row {
            id: buttons
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Repeater {
                model: [["panelside", () => win.side = !win.side], ["left", () => win.current && win.current.view.goBack()],
                        ["right", () => win.current && win.current.view.goForward()], ["refresh", () => win.current && win.current.view.reload()]]
                delegate: Rectangle {
                    required property var modelData
                    width: 36; height: 36; radius: 18
                    color: nb.containsMouse ? Theme.seam2 : "transparent"
                    Glyph { anchors.centerIn: parent; name: modelData[0]; size: 18; color: Theme.ink }
                    MouseArea { id: nb; anchors.fill: parent; hoverEnabled: true; onClicked: modelData[1]() }
                }
            }
        }
        Rectangle {
            anchors.left: buttons.right; anchors.leftMargin: 4
            anchors.right: parent.right; anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            height: 38
            radius: 19
            color: Theme.inside
            border.color: address.activeFocus ? win.c : Theme.seam2
            Glyph { id: aic; x: 14; anchors.verticalCenter: parent.verticalCenter; name: win.current && win.current.url ? "globe" : "search"; size: 18; color: Theme.haze }
            TextInput {
                id: address
                anchors.left: aic.right; anchors.leftMargin: 10
                anchors.right: parent.right; anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.font; font.pixelSize: 15
                color: Theme.ink
                selectionColor: win.c
                clip: true
                text: win.current ? win.current.url : ""
                Text { visible: !address.text && !address.activeFocus; text: "Search or type an address"; font: address.font; color: Theme.ash }
                onAccepted: { win.visit(text); focus = false; }
            }
        }
    }

    // Tabs: on the side (default) or on top
    Rectangle {
        id: tabBar
        anchors.top: nav.bottom
        width: win.side ? 210 : parent.width
        height: win.side ? parent.height - nav.height : 40
        color: win.side ? Theme.night : Theme.inside
        Rectangle { visible: win.side; anchors.right: parent.right; width: 1; height: parent.height; color: Theme.seam }
        Flow {
            x: win.side ? 8 : 10
            y: win.side ? 10 : 6
            width: parent.width - (win.side ? 16 : 20)
            spacing: win.side ? 3 : 4
            flow: Flow.LeftToRight
            Repeater {
                model: tabs
                delegate: Rectangle {
                    id: tab
                    required property int index
                    readonly property var page: views.count > index ? views.itemAt(index) : null
                    readonly property string name: page && page.url ? (page.title || page.url) : "New tab"
                    readonly property bool on: index === win.cur
                    width: win.side ? parent.width : Math.min(190, tlabel.implicitWidth + 70)
                    height: 36
                    radius: win.side ? 10 : 11
                    color: on ? (win.side ? Theme.tint(win.c, 0.15) : Theme.hull2) : "transparent"
                    Glyph { id: tic; x: 14; anchors.verticalCenter: parent.verticalCenter; name: tab.page && tab.page.url ? "globe" : "waves"; size: 14; color: tab.on ? Theme.ink : Theme.haze }
                    Text {
                        id: tlabel
                        anchors.left: tic.right; anchors.leftMargin: 9
                        anchors.right: closeBtn.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: tab.name; elide: Text.ElideRight
                        font.family: Theme.font; font.pixelSize: 14
                        color: tab.on ? Theme.ink : Theme.haze
                    }
                    MouseArea { anchors.fill: parent; onClicked: win.cur = tab.index }
                    Item {
                        id: closeBtn
                        anchors.right: parent.right
                        width: 32; height: parent.height
                        Glyph { anchors.centerIn: parent; name: "x"; size: 14; color: Theme.haze }
                        MouseArea { anchors.fill: parent; onClicked: win.closeTab(tab.index) }
                    }
                }
            }
            Item {
                width: win.side ? parent.width : 40
                height: 36
                Row {
                    x: 14; anchors.verticalCenter: parent.verticalCenter; spacing: 9
                    Glyph { name: "plus"; size: 14; color: Theme.haze }
                    Text { visible: win.side; text: "New tab"; font.family: Theme.font; font.pixelSize: 14; color: Theme.haze }
                }
                MouseArea { anchors.fill: parent; onClicked: win.newTab("") }
            }
        }
    }

    // Pages
    Item {
        id: pages
        anchors.top: win.side ? nav.bottom : tabBar.bottom
        anchors.left: win.side ? tabBar.right : parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        Repeater {
            id: views
            model: tabs
            delegate: Item {
                id: page
                required property int index
                required property string start
                property string url: start
                property string title: view.title
                property alias view: view
                anchors.fill: parent
                visible: index === win.cur
                function go(u) { url = u; view.url = u; }
                WebEngineView {
                    id: view
                    anchors.fill: parent
                    visible: page.url !== ""
                    url: page.start
                    backgroundColor: Theme.night
                    onUrlChanged: if (url.toString() !== "") page.url = url.toString()
                    onNewWindowRequested: (request) => { win.newTab(request.requestedUrl.toString()); }
                }
            }
        }
        NewTab {
            id: home
            anchors.fill: parent
            visible: !win.current || win.current.url === ""
            accent: win.c
            onGo: (text) => win.visit(text)
        }
    }
}

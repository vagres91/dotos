// PDF: the Dotos PDF reader. Pages on the night background, page thumbnails on the side, zoom, find, open in Pdev to edit.
import QtQuick
import QtQuick.Window
import QtQuick.Dialogs
import org.dotos.kit

Window {
    id: app
    width: 1100
    height: 780
    minimumWidth: 520
    minimumHeight: 380
    visible: true
    color: Pal.night
    title: (path ? path.split("/").pop() : "PDF") + " — PDF"

    readonly property color c: "#e5482f"
    property string path: ""
    property var info: ({ pages: 0, w: 595, h: 842, title: "" })
    property real zoom: 1
    property bool sideOpen: width > 820
    property var pagesText: []
    property var hits: []
    property int hit: -1
    readonly property real pw: info.w * 1.3333 * zoom      // page width on screen, at 96 dpi
    readonly property real ph: info.h * 1.3333 * zoom
    readonly property int page: Math.min(info.pages, Math.max(1, Math.floor((view.contentY + view.height / 3) / (ph + 16)) + 1))

    function open_(p) {
        path = p;
        info = Sys.pdfInfo(p);
        pagesText = [];
        hits = []; hit = -1;
        fitLater.restart();
        view.contentY = 0;
        if (!info.pages) toast.show("This PDF can’t be read");
    }
    Timer { id: fitLater; interval: 80; onTriggered: app.zoom = Math.min(1.4, Math.max(0.5, (view.width - 80) / (app.info.w * 1.3333))) }
    function goPage(n) { view.contentY = Math.max(0, (Math.max(1, Math.min(info.pages, n)) - 1) * (ph + 16)); }
    function search(s) {
        if (!s) { hits = []; hit = -1; return; }
        if (!pagesText.length) pagesText = Sys.pdfText(path).split("\f");
        const L = [];
        pagesText.forEach((t, i) => { if (t.toLowerCase().indexOf(s.toLowerCase()) >= 0) L.push(i + 1); });
        hits = L; hit = L.length ? 0 : -1;
        if (L.length) goPage(L[0]); else toast.show("Not found");
    }
    function nextHit(d) { if (!hits.length) return; hit = (hit + d + hits.length) % hits.length; goPage(hits[hit]); }

    FileDialog { id: openDialog; title: "Open a PDF"; nameFilters: ["PDF (*.pdf)"]
        onAccepted: app.open_(decodeURIComponent(selectedFile.toString().replace("file://", ""))) }
    Component.onCompleted: { const a = Sys.args.filter(x => !x.startsWith("-"))[0]; if (a) Qt.callLater(() => open_(a)); }
    Shortcut { sequence: "Ctrl+O"; onActivated: openDialog.open() }
    Shortcut { sequence: "Ctrl+F"; onActivated: find.focus_() }
    Shortcut { sequences: ["Ctrl++", "Ctrl+="]; onActivated: app.zoom = Math.min(3, app.zoom + 0.1) }
    Shortcut { sequence: "Ctrl+-"; onActivated: app.zoom = Math.max(0.3, app.zoom - 0.1) }
    Shortcut { sequences: ["PgDown"]; onActivated: app.goPage(app.page + 1) }
    Shortcut { sequences: ["PgUp"]; onActivated: app.goPage(app.page - 1) }
    Shortcut { sequence: "Home"; onActivated: app.goPage(1) }
    Shortcut { sequence: "End"; onActivated: app.goPage(app.info.pages) }

    AppTop {
        id: top
        icon: "fileText"; name: "PDF"; c: app.c
        file: app.path ? app.path.split("/").pop() : ""
        actions: [
            TextBtn { text: "Edit in Pdev"; icon: "pencil"; enabled_: app.path !== ""; onClicked: Sys.start(["dotbase", "--app", "pdev", app.path]) },
            TextBtn { text: "Open"; icon: "folderOpen"; main: true; c: app.c; on: "#ffffff"; onClicked: openDialog.open() }
        ]
        Btn { icon: "panelside"; on: app.sideOpen; onClicked: app.sideOpen = !app.sideOpen }
        Sep {}
        Btn { icon: "left"; rotation: 90; enabled_: app.page > 1; onClicked: app.goPage(app.page - 1) }
        Text { anchors.verticalCenter: parent.verticalCenter; leftPadding: 6; rightPadding: 6
            text: app.info.pages ? app.page + " / " + app.info.pages : "–"; font.family: Pal.font; font.pixelSize: 14; color: Pal.ink }
        Btn { icon: "right"; rotation: 90; enabled_: app.page < app.info.pages; onClicked: app.goPage(app.page + 1) }
        Sep {}
        Btn { icon: "zoomOut"; onClicked: app.zoom = Math.max(0.3, app.zoom - 0.1) }
        Text { anchors.verticalCenter: parent.verticalCenter; width: 50; horizontalAlignment: Text.AlignHCenter
            text: Math.round(app.zoom * 100) + "%"; font.family: Pal.font; font.pixelSize: 14; color: Pal.ink }
        Btn { icon: "zoomIn"; onClicked: app.zoom = Math.min(3, app.zoom + 0.1) }
        Btn { icon: "maximize"; onClicked: app.zoom = Math.max(0.3, (view.width - 80) / (app.info.w * 1.3333)) }
        Sep {}
        Find {
            id: find
            width: 230; height: 36
            anchors.verticalCenter: parent.verticalCenter
            c: app.c
            placeholder: "Find in the PDF"
            onAccepted: app.hits.length && text === lastSearch ? app.nextHit(1) : (lastSearch = text, app.search(text))
            property string lastSearch: ""
            onEscaped: { text = ""; app.search(""); }
        }
        Text { visible: app.hits.length > 0; anchors.verticalCenter: parent.verticalCenter; leftPadding: 8
            text: (app.hit + 1) + " of " + app.hits.length + " pages"; font.family: Pal.font; font.pixelSize: 13; color: Pal.haze }
    }

    // ---- thumbnails ----
    Item {
        id: side
        anchors.top: top.bottom
        anchors.bottom: parent.bottom
        width: app.sideOpen && app.info.pages ? 170 : 0
        clip: true
        Behavior on width { NumberAnimation { duration: 160 } }
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Pal.seam }
        ListView {
            id: thumbs
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12
            clip: true
            model: app.info.pages
            delegate: Column {
                required property int index
                width: thumbs.width
                spacing: 4
                Rectangle {
                    width: parent.width; height: width * app.info.h / app.info.w
                    color: "#ffffff"; radius: 3
                    border.color: app.page === index + 1 ? app.c : Pal.seam2; border.width: app.page === index + 1 ? 2 : 1
                    Image { anchors.fill: parent; anchors.margins: 2; asynchronous: true; fillMode: Image.PreserveAspectFit
                        source: thumbs.visible && app.path ? Sys.pdfPage(app.path, index + 1, 24) : "" }
                    MouseArea { anchors.fill: parent; onClicked: app.goPage(index + 1) }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: index + 1; font.family: Pal.font; font.pixelSize: 12; color: Pal.ash }
            }
        }
    }

    // ---- pages ----
    Flickable {
        id: view
        anchors.top: top.bottom
        anchors.bottom: parent.bottom
        anchors.left: side.right
        anchors.right: parent.right
        contentWidth: Math.max(width, app.pw + 80)
        contentHeight: app.info.pages * (app.ph + 16) + 40
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Repeater {
            model: app.info.pages
            delegate: Rectangle {
                required property int index
                readonly property bool near: Math.abs(index + 1 - app.page) <= 2
                x: Math.max(40, (view.width - width) / 2)
                y: 20 + index * (app.ph + 16)
                width: app.pw; height: app.ph
                color: "#ffffff"
                Image {
                    anchors.fill: parent
                    asynchronous: true
                    cache: false
                    smooth: true
                    // drawn at the zoom, rounded so a small zoom change doesn't draw again
                    source: parent.near && app.path ? Sys.pdfPage(app.path, index + 1, Math.round(96 * Math.min(2.5, Math.max(0.5, Math.ceil(app.zoom * 4) / 4)) * Screen.devicePixelRatio)) : ""
                }
                Text { visible: !parent.children[0].source.toString(); anchors.centerIn: parent; text: index + 1; font.family: Pal.font; font.pixelSize: 40; color: "#d8d2c2" }
            }
        }
        // nothing open yet
        Column {
            visible: !app.path
            anchors.centerIn: parent
            spacing: 14
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 72; height: 72; radius: 36; color: Pal.tint(app.c, 0.15)
                Ico { anchors.centerIn: parent; name: "fileText"; size: 32; color: app.c } }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Open a PDF to read it"; font.family: Pal.font; font.pixelSize: 18; font.weight: Font.DemiBold; color: Pal.ink }
            TextBtn { anchors.horizontalCenter: parent.horizontalCenter; text: "Open"; icon: "folderOpen"; main: true; c: app.c; on: "#ffffff"; onClicked: openDialog.open() }
        }
    }
    Bar { flick: view }
    Toast { id: toast }
}

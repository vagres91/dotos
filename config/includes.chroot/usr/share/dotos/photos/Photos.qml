// Photos: opens pictures from Files and Core. One picture at a time, zoom, turn, the others in the folder below.
import QtQuick
import QtQuick.Window
import org.dotos.ui
import org.dotos.kit

Window {
    id: app
    width: 1000
    height: 700
    minimumWidth: 420
    minimumHeight: 300
    visible: true
    color: Pal.night
    title: (file ? file.split("/").pop() : "Photos") + " — Photos"

    readonly property color c: "#19c0e6"
    property string file: ""
    property var list: []
    property int idx: list.indexOf(file)
    property real zoom: 0          // 0 = fit
    property int turn: 0
    property bool strip: true
    readonly property real shown: zoom || fitScale

    readonly property real fitScale: img.implicitWidth ? Math.min(1, Math.min(view.width / (turn % 180 ? img.implicitHeight : img.implicitWidth), view.height / (turn % 180 ? img.implicitWidth : img.implicitHeight))) : 1
    function url(p) { return "file://" + encodeURI(p).replace(/#/g, "%23").replace(/\?/g, "%3F"); }
    function load(p) {
        file = p;
        zoom = 0; turn = 0;
        const dir = Sys.parent(p);
        list = Sys.list(dir, false).filter(e => e.kind === "pic").map(e => e.path).sort((a, b) => a.localeCompare(b, "tr", { numeric: true }));
    }
    function step(n) { if (list.length) load(list[(idx + n + list.length) % list.length]); }
    function setZoom(z) { zoom = Math.max(0.05, Math.min(16, z)); }
    function trash() {
        if (!file) return;
        const next = list.length > 1 ? list[(idx + 1) % list.length] : "";
        Sys.trash([file]);
        toast.show("Moved to Trash");
        if (next) load(next); else { file = ""; list = []; }
    }
    Component.onCompleted: {
        const a = Sys.args.filter(x => !x.startsWith("-"));
        if (a.length) load(decodeURIComponent(a[0].replace(/^file:\/\//, "")));
    }

    function menuList() {
        return [["zoomIn", "Zoom in", () => setZoom(shown * 1.25), "+"], ["zoomOut", "Zoom out", () => setZoom(shown / 1.25), "-"], ["minimize", "Fit to window", () => zoom = 0, "F"],
            ["", "Real size", () => zoom = 1, "1"], 0, ["rotate", "Turn right", () => turn = (turn + 90) % 360, "R"], 0,
            ["copy", "Copy the picture", () => Sys.copyFiles([file]), "Ctrl+C", { off: !file }], ["folder", "Show in Files", () => Sys.start(["dotos-files", file]), "", { off: !file }],
            ["photos", "Open in Media", () => Sys.start(["gio", "launch", "/usr/local/share/applications/dotbase-media.desktop", file]), "", { off: !file }], 0,
            ["", "Pictures below", () => strip = !strip, "S", { on: strip }], ["trash", "Move to Trash", trash, "Del", { off: !file }]];
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: (e) => {
            const k = e.key, ctrl = e.modifiers & Qt.ControlModifier;
            const f = ctrl ? ({ [Qt.Key_C]: () => Sys.copyFiles([app.file]), [Qt.Key_Plus]: () => app.setZoom(app.shown * 1.25), [Qt.Key_Equal]: () => app.setZoom(app.shown * 1.25),
                               [Qt.Key_Minus]: () => app.setZoom(app.shown / 1.25), [Qt.Key_0]: () => app.zoom = 0 })[k]
                : ({ [Qt.Key_Right]: () => app.step(1), [Qt.Key_Left]: () => app.step(-1), [Qt.Key_Space]: () => app.step(1), [Qt.Key_Backspace]: () => app.step(-1),
                     [Qt.Key_Plus]: () => app.setZoom(app.shown * 1.25), [Qt.Key_Equal]: () => app.setZoom(app.shown * 1.25), [Qt.Key_Minus]: () => app.setZoom(app.shown / 1.25),
                     [Qt.Key_F]: () => app.zoom = 0, [Qt.Key_1]: () => app.zoom = 1, [Qt.Key_R]: () => app.turn = (app.turn + 90) % 360, [Qt.Key_S]: () => app.strip = !app.strip,
                     [Qt.Key_Delete]: app.trash, [Qt.Key_F11]: () => app.visibility = app.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen,
                     [Qt.Key_Escape]: () => { if (app.visibility === Window.FullScreen) app.visibility = Window.Windowed; } })[k];
            if (f) { e.accepted = true; f(); }
        }
    }

    // the picture
    Flickable {
        id: view
        anchors.top: parent.top
        anchors.bottom: bottomBar.top
        width: parent.width
        clip: true
        contentWidth: Math.max(width, box.width)
        contentHeight: Math.max(height, box.height)
        boundsBehavior: Flickable.StopAtBounds
        Item {
            id: box
            width: (app.turn % 180 ? img.implicitHeight : img.implicitWidth) * app.shown
            height: (app.turn % 180 ? img.implicitWidth : img.implicitHeight) * app.shown
            x: Math.max(0, (view.width - width) / 2)
            y: Math.max(0, (view.height - height) / 2)
            Image {
                id: img
                anchors.centerIn: parent
                width: implicitWidth * app.shown
                height: implicitHeight * app.shown
                rotation: app.turn
                source: app.file ? app.url(app.file) : ""
                asynchronous: true
                smooth: true
                mipmap: app.shown < 1
                autoTransform: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 160 } }
                Behavior on rotation { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: (m) => { const p = mapToItem(app.contentItem, m.x, m.y); menu.openAt(app.menuList(), p.x, p.y); }
            onWheel: (w) => {
                if (w.modifiers & Qt.ControlModifier || true) {
                    const old = app.shown, nz = Math.max(0.05, Math.min(16, old * (w.angleDelta.y > 0 ? 1.15 : 1 / 1.15)));
                    app.zoom = nz;
                }
            }
        }
        TapHandler { onDoubleTapped: app.zoom = app.zoom ? 0 : 1 }
    }
    Column {
        visible: !app.file || img.status === Image.Error
        anchors.centerIn: view
        spacing: 12
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 64; height: 64; radius: 32; color: Pal.tint(app.c, 0.17)
            Ico { anchors.centerIn: parent; name: "photos"; size: 30; color: app.c } }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: img.status === Image.Error ? "This picture can’t be opened" : "Open a picture from Files"; font.family: Pal.font; font.pixelSize: 16; color: Pal.haze }
    }
    // arrows on the sides
    Repeater {
        model: app.list.length > 1 ? [-1, 1] : []
        delegate: Rectangle {
            required property int modelData
            x: modelData < 0 ? 16 : app.width - width - 16
            anchors.verticalCenter: view.verticalCenter
            width: 44; height: 44; radius: 22
            color: am.containsMouse ? Pal.hull3 : Pal.tint(Pal.hull3, 0.7)
            border.color: Pal.seam3
            opacity: am.containsMouse || hoverAll.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 150 } }
            Ico { anchors.centerIn: parent; name: modelData < 0 ? "left" : "right"; size: 20; color: Pal.ink }
            MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: app.step(modelData) }
        }
    }
    HoverHandler { id: hoverAll }

    // bottom: the folder's pictures and the tools
    Rectangle {
        id: bottomBar
        anchors.bottom: parent.bottom
        width: parent.width
        height: (app.strip && app.list.length > 1 ? 78 : 0) + 50
        color: Pal.hull
        Rectangle { width: parent.width; height: 1; color: Pal.seam2 }
        ListView {
            id: stripView
            visible: app.strip && app.list.length > 1
            y: 10
            x: 10
            width: parent.width - 20
            height: 60
            orientation: ListView.Horizontal
            spacing: 6
            clip: true
            model: app.list
            currentIndex: app.idx
            highlightFollowsCurrentItem: true
            preferredHighlightBegin: width / 2 - 40
            preferredHighlightEnd: width / 2 + 40
            highlightRangeMode: ListView.ApplyRange
            delegate: Rectangle {
                required property string modelData
                required property int index
                width: 80; height: 60
                radius: 8
                color: Pal.inside
                border.width: 2
                border.color: index === app.idx ? app.c : "transparent"
                clip: true
                Image { anchors.fill: parent; anchors.margins: 2; source: app.url(modelData); sourceSize: Qt.size(160, 120); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                MouseArea { anchors.fill: parent; onClicked: app.load(modelData) }
            }
        }
        Item {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 50
            Text {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - tools.width - 40
                elide: Text.ElideMiddle
                font.family: Pal.font; font.pixelSize: 13
                color: Pal.haze
                text: app.file ? app.file.split("/").pop() + (img.implicitWidth ? "  ·  " + img.implicitWidth + " × " + img.implicitHeight : "") + (app.list.length > 1 ? "  ·  " + (app.idx + 1) + " of " + app.list.length : "") : ""
            }
            Row {
                id: tools
                anchors.right: parent.right; anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Btn { icon: "zoomOut"; onClicked: app.setZoom(app.shown / 1.25) }
                Text { width: 48; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; text: Math.round(app.shown * 100) + "%"; font.family: Pal.font; font.pixelSize: 13; color: Pal.haze
                    MouseArea { anchors.fill: parent; onClicked: app.zoom = app.zoom ? 0 : 1 } }
                Btn { icon: "zoomIn"; onClicked: app.setZoom(app.shown * 1.25) }
                Btn { icon: "minimize"; on: app.zoom === 0; onClicked: app.zoom = 0 }
                Btn { icon: "rotate"; onClicked: app.turn = (app.turn + 90) % 360 }
                Btn { icon: "trash"; enabled_: !!app.file; onClicked: app.trash() }
                Btn { id: mb; icon: "morecircle"; onClicked: { const p = mb.mapToItem(app.contentItem, 0, 0); menu.openAt(app.menuList(), Math.max(6, p.x + mb.width - 250), p.y - 440); } }
            }
        }
    }
    PopMenu { id: menu; parent: app.contentItem }
    Toast { id: toast }
}

// Screenshot: a small bar to pick Screen, Window or Area, then a card with the picture: copy it, show it, open it.
import QtQuick
import QtQuick.Window
import org.dotos.ui
import org.dotos.kit

Window {
    id: bar
    width: 560
    height: 70
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    color: "transparent"
    title: "Screenshot"
    visible: false

    readonly property color c: "#19c0e6"
    property string mode: Sys.conf("Screenshot", "mode", "full")
    property int delay: Number(Sys.conf("Screenshot", "delay", "0"))
    property string tmp: ""
    property string saved: ""
    onModeChanged: Sys.setConf("Screenshot", "mode", mode)
    onDelayChanged: Sys.setConf("Screenshot", "delay", delay)

    function take(m) {
        mode = m;
        bar.visible = false;
        result.visible = false;
        Sys.take(m, delay);
    }
    Component.onCompleted: {
        const a = Sys.args;
        if (a.indexOf("--full") >= 0) take("full");
        else if (a.indexOf("--window") >= 0) take("window");
        else if (a.indexOf("--area") >= 0) take("area");
        else { visible = true; requestActivate(); }
    }
    Connections {
        target: Sys
        function onDone(tag, out) {
            if (tag !== "shot") return;
            bar.tmp = out.trim();
            if (!Sys.exists(bar.tmp)) { bar.saved = ""; result.show(); return; }
            if (bar.mode === "area") area.begin(bar.tmp);
            else { bar.saved = Sys.keep(bar.tmp); result.show(); }
        }
    }

    // ---- the bar ----
    Rectangle {
        anchors.fill: parent
        radius: 22
        color: Pal.hull3
        border.color: Pal.seam3
        Row {
            anchors.centerIn: parent
            spacing: 6
            Repeater {
                model: [["full", "monitor", "Screen"], ["window", "windowplus", "Window"], ["area", "dashSquare", "Area"]]
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool on: bar.mode === modelData[0]
                    width: r.implicitWidth + 24; height: 44; radius: 14
                    color: on ? Pal.tint(bar.c, 0.2) : (m.containsMouse ? Pal.seam2 : "transparent")
                    border.color: on ? bar.c : "transparent"
                    Row { id: r; anchors.centerIn: parent; spacing: 8
                        Ico { name: modelData[1]; size: 18; color: parent.parent.on ? bar.c : Pal.ink; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: modelData[2]; font.family: Pal.font; font.pixelSize: 14; color: Pal.ink; anchors.verticalCenter: parent.verticalCenter } }
                    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: bar.mode = modelData[0]; onDoubleClicked: bar.take(modelData[0]) }
                }
            }
            Rectangle { width: 1; height: 30; color: Pal.seam3; anchors.verticalCenter: parent.verticalCenter }
            Rectangle {
                width: tr.implicitWidth + 20; height: 44; radius: 14
                color: tm.containsMouse ? Pal.seam2 : "transparent"
                Row { id: tr; anchors.centerIn: parent; spacing: 6
                    Ico { name: "timer"; size: 17; color: Pal.haze; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: bar.delay ? bar.delay + " s" : "Now"; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze; anchors.verticalCenter: parent.verticalCenter } }
                MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: bar.delay = ({ 0: 3, 3: 5, 5: 10, 10: 0 })[bar.delay] || 0 }
            }
            TextBtn { anchors.verticalCenter: parent.verticalCenter; text: "Capture"; main: true; c: bar.c; on: "#04222c"; onClicked: bar.take(bar.mode) }
            Btn { anchors.verticalCenter: parent.verticalCenter; icon: "x"; onClicked: Qt.quit() }
        }
    }
    Item { focus: true; Keys.onEscapePressed: Qt.quit(); Keys.onReturnPressed: bar.take(bar.mode) }

    // ---- choosing an area on a still picture of the screen ----
    Window {
        id: area
        flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
        color: "black"
        visible: false
        property real sx: 0
        property real sy: 0
        property real ex: 0
        property real ey: 0
        property bool dragging: false
        function begin(p) { still.source = ""; still.source = "file://" + p; sx = sy = ex = ey = 0; showFullScreen(); requestActivate(); }
        readonly property real rx: Math.min(sx, ex)
        readonly property real ry: Math.min(sy, ey)
        readonly property real rw: Math.abs(ex - sx)
        readonly property real rh: Math.abs(ey - sy)
        function finish() {
            const k = still.implicitWidth / area.width;
            area.visible = false;
            if (rw < 4 || rh < 4) { Qt.quit(); return; }
            bar.saved = Sys.crop(bar.tmp, rx * k, ry * k, rw * k, rh * k);
            result.show();
        }
        Image { id: still; anchors.fill: parent; fillMode: Image.Stretch; cache: false }
        // dark everywhere but the chosen part
        Rectangle { x: 0; y: 0; width: parent.width; height: area.ry; color: "#80000000" }
        Rectangle { x: 0; y: area.ry + area.rh; width: parent.width; height: parent.height - y; color: "#80000000" }
        Rectangle { x: 0; y: area.ry; width: area.rx; height: area.rh; color: "#80000000" }
        Rectangle { x: area.rx + area.rw; y: area.ry; width: parent.width - x; height: area.rh; color: "#80000000" }
        Rectangle { x: area.rx; y: area.ry; width: area.rw; height: area.rh; color: "transparent"; border.color: bar.c; border.width: 2; visible: area.rw > 0 }
        Rectangle {
            visible: area.rw > 0
            x: Math.min(area.rx, area.width - width - 8); y: area.ry + area.rh + 10 > area.height - 40 ? area.ry - 40 : area.ry + area.rh + 10
            width: sz.implicitWidth + 20; height: 30; radius: 15
            color: Pal.hull3
            Text { id: sz; anchors.centerIn: parent; text: Math.round(area.rw * still.implicitWidth / Math.max(1, area.width)) + " × " + Math.round(area.rh * still.implicitWidth / Math.max(1, area.width)); font.family: Pal.font; font.pixelSize: 13; color: Pal.ink }
        }
        Rectangle {
            visible: area.rw === 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: 40
            width: hint.implicitWidth + 32; height: 40; radius: 20
            color: Pal.hull3
            Text { id: hint; anchors.centerIn: parent; text: "Drag over the part you want. Esc to stop."; font.family: Pal.font; font.pixelSize: 14; color: Pal.ink }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.CrossCursor
            onPressed: (m) => { area.sx = area.ex = m.x; area.sy = area.ey = m.y; area.dragging = true; }
            onPositionChanged: (m) => { if (area.dragging) { area.ex = m.x; area.ey = m.y; } }
            onReleased: { area.dragging = false; area.finish(); }
        }
        Item { focus: true; Keys.onEscapePressed: Qt.quit() }
    }

    // ---- the result ----
    Window {
        id: result
        width: 520
        height: 420
        minimumWidth: 400
        minimumHeight: 320
        color: Pal.night
        title: "Screenshot"
        visible: false
        function show() { visible = true; requestActivate(); }
        onClosing: Qt.quit()
        Rectangle {
            id: pic
            x: 16; y: 16
            width: parent.width - 32
            height: parent.height - 32 - 60
            radius: 14
            color: Pal.inside
            border.color: Pal.seam2
            clip: true
            Image { anchors.fill: parent; anchors.margins: 8; fillMode: Image.PreserveAspectFit; source: bar.saved ? "file://" + bar.saved : ""; asynchronous: true; cache: false; smooth: true; mipmap: true }
            Column {
                visible: !bar.saved
                anchors.centerIn: parent
                spacing: 8
                Ico { anchors.horizontalCenter: parent.horizontalCenter; name: "camera"; size: 30; color: Pal.haze }
                Text { text: "The screenshot didn’t work. Try again."; font.family: Pal.font; font.pixelSize: 14; color: Pal.haze }
            }
        }
        Text {
            x: 18
            anchors.bottom: parent.bottom; anchors.bottomMargin: 28
            width: parent.width - btns.width - 50
            elide: Text.ElideRight
            text: bar.saved ? "Copied, and saved in Pictures / Screenshots" : ""
            font.family: Pal.font; font.pixelSize: 13; color: Pal.haze
        }
        Row {
            id: btns
            anchors.right: parent.right; anchors.rightMargin: 16
            anchors.bottom: parent.bottom; anchors.bottomMargin: 16
            spacing: 6
            Btn { icon: "camera"; onClicked: { result.visible = false; bar.visible = true; bar.requestActivate(); } }
            Btn { icon: "folder"; enabled_: bar.saved !== ""; onClicked: Sys.start(["dotos-files", bar.saved]) }
            Btn { icon: "trash"; enabled_: bar.saved !== ""; onClicked: { Sys.trash([bar.saved]); Qt.quit(); } }
            TextBtn { text: "Open"; enabled_: bar.saved !== ""; onClicked: { Sys.start(["dotos-photos", bar.saved]); Qt.quit(); } }
            TextBtn { text: "Done"; main: true; c: bar.c; on: "#04222c"; onClicked: Qt.quit() }
        }
        Item { focus: true; Keys.onEscapePressed: Qt.quit(); Keys.onPressed: (e) => { if (e.key === Qt.Key_C && (e.modifiers & Qt.ControlModifier)) Sys.copyImage(bar.saved); } }
    }
}

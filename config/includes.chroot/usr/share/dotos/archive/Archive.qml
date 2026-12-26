// Archive: shows what is inside a zip, tar or 7z file and takes it out. Files also has "Extract here" and "Compress to zip".
import QtQuick
import QtQuick.Window
import org.dotos.ui
import org.dotos.kit

Window {
    id: app
    width: 720
    height: 520
    minimumWidth: 400
    minimumHeight: 300
    visible: true
    color: Pal.night
    title: (file ? file.split("/").pop() : "Archive") + " — Archive"

    readonly property color c: "#f2b01e"
    property string file: ""
    property var items: []
    property string q: ""
    readonly property var shown: q ? items.filter(i => i.name.toLowerCase().indexOf(q.toLowerCase()) >= 0) : items
    Component.onCompleted: {
        const a = Sys.args.filter(x => !x.startsWith("-"));
        if (a.length) { file = decodeURIComponent(a[0].replace(/^file:\/\//, "")); items = Sys.archiveList(file); }
    }
    function extract() {
        const d = Sys.extract(file);
        if (d) { toast.show("Taken out to " + d.split("/").pop()); Sys.start(["dotos-files", d]); }
        else toast.show("Couldn’t open this archive");
    }

    Rectangle {
        id: top
        width: parent.width
        height: 72
        color: Pal.hull
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Pal.seam2 }
        Rectangle { id: ic; x: 16; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; radius: 20; color: Pal.tint(app.c, 0.17)
            Ico { anchors.centerIn: parent; name: "archive"; size: 19; color: app.c } }
        Column {
            anchors.left: ic.right; anchors.leftMargin: 12
            anchors.right: btns.left; anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            Text { width: parent.width; elide: Text.ElideMiddle; text: app.file ? app.file.split("/").pop() : "No archive"; font.family: Pal.font; font.pixelSize: 16; font.weight: Font.Bold; color: Pal.ink }
            Text { text: app.items.filter(i => !i.dir).length + " files inside"; font.family: Pal.font; font.pixelSize: 13; color: Pal.haze }
        }
        Row {
            id: btns
            anchors.right: parent.right; anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            TextBtn { text: "Show in Files"; icon: "folder"; visible: app.width > 560; onClicked: Sys.start(["dotos-files", app.file]) }
            TextBtn { text: "Extract"; icon: "download"; main: true; c: app.c; on: "#1d1400"; enabled_: app.items.length > 0; onClicked: app.extract() }
        }
    }
    Find {
        id: find
        anchors.top: top.bottom; anchors.topMargin: 10
        x: 12; width: parent.width - 24; height: 38
        c: app.c
        placeholder: "Find inside"
        onTextChanged: app.q = text
    }
    ListView {
        id: list
        anchors.top: find.bottom; anchors.topMargin: 8
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: app.shown
        delegate: Item {
            required property var modelData
            width: list.width
            height: 36
            readonly property int depth: modelData.name.replace(/\/$/, "").split("/").length - 1
            Row {
                x: 18 + Math.min(parent.depth, 8) * 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10
                Ico { name: modelData.dir ? "folder" : "file"; size: 16; color: modelData.dir ? "#2f93d6" : Pal.haze; anchors.verticalCenter: parent.verticalCenter }
                Text { text: modelData.name.replace(/\/$/, "").split("/").pop(); font.family: Pal.font; font.pixelSize: 14; color: Pal.ink; anchors.verticalCenter: parent.verticalCenter }
            }
            Text { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; visible: !modelData.dir; text: modelData.size; font.family: Pal.font; font.pixelSize: 13; color: Pal.ash }
            Rectangle { anchors.bottom: parent.bottom; x: 12; width: parent.width - 24; height: 1; color: Pal.seam }
        }
    }
    Bar { flick: list }
    Text { visible: app.file && !app.items.length; anchors.centerIn: list; text: "This archive is empty or can’t be read"; font.family: Pal.font; font.pixelSize: 15; color: Pal.haze }
    Toast { id: toast }
}

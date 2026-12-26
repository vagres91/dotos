// Calendar, the built-in Dotos app: month view with events, and an agenda (like the preview's Calendar)
import QtQuick
import QtQuick.Window
import org.dotos.ui

Window {
    id: win
    width: 940
    height: 640
    visible: true
    title: "Calendar"
    color: Theme.night

    readonly property color c: Theme.ink
    readonly property var colours: ["#2f93d6", "#ff5b37", "#8b4af0", "#19c0e6", "#5d67ee", "#1fbf8f", "#e2449a", "#f2b01e"]
    readonly property var names: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
    property int tab: 0
    property date today: new Date(new Date().getFullYear(), new Date().getMonth(), new Date().getDate())
    property date sel: today
    property date at: new Date(today.getFullYear(), today.getMonth(), 1)
    property var events: ({})     // "2026-12-26": [{ t, h, c }]
    property int version: 0       // bumps when events change, so views redraw

    function key(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function on(d) { version; return (events[key(d)] || []).slice().sort((a, b) => a.h < b.h ? -1 : 1); }
    function long(d) { return Qt.locale("en_GB").toString(d, "dddd d MMMM"); }
    function save() { store.write("events.json", JSON.stringify(events)); version++; }
    function add(d, text, time) {
        const t = text.trim();
        if (!t) return false;
        const k = key(d);
        const all = Object.values(events).reduce((n, l) => n + l.length, 0);
        (events[k] = events[k] || []).push({ t: t, h: time || "09:00", c: colours[all % colours.length] });
        save();
        return true;
    }
    function remove(d, e) {
        const k = key(d), l = events[k] || [];
        const i = l.findIndex(x => x.t === e.t && x.h === e.h);
        if (i >= 0) l.splice(i, 1);
        if (!l.length) delete events[k];
        save();
    }
    Component.onCompleted: { try { events = JSON.parse(store.read("events.json") || "{}"); } catch (e) { events = {}; } version++; }
    Timer { interval: 60000; repeat: true; running: true; onTriggered: { const n = new Date(); win.today = new Date(n.getFullYear(), n.getMonth(), n.getDate()); } }

    // Side tabs
    Rectangle {
        id: side
        width: 198
        height: parent.height
        color: "transparent"
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.seam }
        Column {
            x: 10; y: 14
            width: parent.width - 20
            spacing: 3
            Repeater {
                model: [["calendar", "Month"], ["list", "Agenda"]]
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool active: win.tab === index
                    width: parent.width; height: 40; radius: 10
                    color: active ? Theme.tint(win.c, 0.13) : sm.containsMouse ? Theme.hull : "transparent"
                    Glyph { x: 12; anchors.verticalCenter: parent.verticalCenter; name: modelData[0]; size: 18; color: active ? win.c : Theme.haze }
                    Text { x: 39; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; font.family: Theme.font; font.pixelSize: 14; font.weight: active ? Font.DemiBold : Font.Normal; color: active ? Theme.ink : Theme.haze }
                    Rectangle { visible: active; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: win.c }
                    MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: win.tab = index }
                }
            }
        }
    }

    component Btn: Rectangle {
        id: b
        property string text
        property string icon
        property bool main: false
        signal clicked()
        width: (text ? label.implicitWidth : 0) + (icon ? 18 : 0) + (text && icon ? 8 : 0) + 30
        height: 38; radius: 10
        color: main ? (bm.containsMouse ? Qt.lighter(win.c, 1.1) : win.c) : bm.containsMouse ? Theme.hull3 : Theme.hull2
        border.color: main ? "transparent" : bm.containsMouse ? Theme.seam3 : Theme.seam2
        Row {
            anchors.centerIn: parent
            spacing: 8
            Glyph { visible: b.icon !== ""; anchors.verticalCenter: parent.verticalCenter; name: b.icon; size: 17; color: b.main ? Theme.night : Theme.ink }
            Text { id: label; visible: b.text !== ""; anchors.verticalCenter: parent.verticalCenter; text: b.text; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold; color: b.main ? Theme.night : Theme.ink }
        }
        MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
    }

    component EventRow: Item {
        id: er
        property var ev
        property date day
        property bool showDay: false
        property bool boxed: false
        width: parent ? parent.width : 200
        height: 48
        Rectangle { anchors.fill: parent; visible: er.boxed; radius: 13; color: Theme.hull; border.color: Theme.seam2 }
        Rectangle { x: er.boxed ? 12 : 0; y: 8; width: 4; height: parent.height - 16; radius: 2; color: er.ev ? er.ev.c : Theme.ink }
        Column {
            x: er.boxed ? 26 : 14
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - 44
            Text { width: parent.width; elide: Text.ElideRight; text: er.ev ? er.ev.t : ""; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.ink }
            Text { width: parent.width; elide: Text.ElideRight; text: (er.showDay ? win.long(er.day) + ", " : "") + (er.ev ? er.ev.h : ""); font.family: Theme.font; font.pixelSize: 13; color: Theme.haze }
        }
        Rectangle {
            anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
            width: 30; height: 30; radius: 15
            color: dm.containsMouse ? Theme.seam2 : "transparent"
            Glyph { anchors.centerIn: parent; name: "trash"; size: 15; color: dm.containsMouse ? Theme.ink : Theme.ash }
            MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; onClicked: win.remove(er.day, er.ev) }
        }
    }

    // The page
    Item {
        id: view
        anchors.left: side.right
        anchors.right: parent.right
        height: parent.height
        clip: true
        Flickable {
            anchors.fill: parent
            anchors.margins: 24
            contentHeight: page.height
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            Column {
                id: page
                width: parent.width
                spacing: 16
                Item {
                    width: parent.width
                    height: 58
                    Column {
                        Text { text: win.tab ? "Agenda" : Qt.locale("en_GB").monthName(win.at.getMonth()) + " " + win.at.getFullYear(); font.family: Theme.font; font.pixelSize: 30; font.weight: Font.Bold; font.letterSpacing: -1; color: Theme.ink }
                        Text { text: win.tab ? (agenda.count ? "What is coming up" : "Nothing is coming up") : "Press a day to see or add events"; font.family: Theme.font; font.pixelSize: 14; color: Theme.haze }
                    }
                    Row {
                        visible: win.tab === 0
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        Btn { icon: "left"; onClicked: win.at = new Date(win.at.getFullYear(), win.at.getMonth() - 1, 1) }
                        Btn { text: "Today"; onClicked: { win.sel = win.today; win.at = new Date(win.today.getFullYear(), win.today.getMonth(), 1); } }
                        Btn { icon: "right"; onClicked: win.at = new Date(win.at.getFullYear(), win.at.getMonth() + 1, 1) }
                    }
                }

                // Month
                Row {
                    visible: win.tab === 0
                    width: parent.width
                    spacing: 20
                    Grid {
                        id: grid
                        width: parent.width - 300
                        columns: 7
                        spacing: 4
                        readonly property real cell: (width - 24) / 7
                        Repeater {
                            model: win.names
                            delegate: Text { required property string modelData; width: grid.cell; horizontalAlignment: Text.AlignHCenter; bottomPadding: 4; text: modelData; font.family: Theme.font; font.pixelSize: 13; color: Theme.ash }
                        }
                        Repeater {
                            model: 42
                            delegate: Rectangle {
                                id: cellBox
                                required property int index
                                readonly property date d: new Date(win.at.getFullYear(), win.at.getMonth(), 1 - ((win.at.getDay() + 6) % 7) + index)
                                readonly property var evs: win.on(d)
                                readonly property bool isToday: d.getTime() === win.today.getTime()
                                readonly property bool isSel: d.getTime() === win.sel.getTime()
                                width: grid.cell; height: 78; radius: 12
                                clip: true
                                color: cm.containsMouse ? Theme.hull2 : Theme.hull
                                border.color: isSel ? Theme.ink : Theme.seam2
                                opacity: d.getMonth() === win.at.getMonth() ? 1 : 0.5
                                Column {
                                    x: 6; y: 6
                                    width: parent.width - 12
                                    spacing: 3
                                    Rectangle {
                                        width: 26; height: 26; radius: 13
                                        color: cellBox.isToday ? Theme.ink : "transparent"
                                        Text { anchors.centerIn: parent; text: cellBox.d.getDate(); font.family: Theme.font; font.pixelSize: 14; font.weight: cellBox.isToday ? Font.Bold : Font.Medium; color: cellBox.isToday ? Theme.night : Theme.ink }
                                    }
                                    Repeater {
                                        model: cellBox.evs.slice(0, 2)
                                        delegate: Rectangle {
                                            required property var modelData
                                            width: parent.width; height: 17; radius: 6
                                            color: Theme.tint(modelData.c, 0.22)
                                            Rectangle { width: 2; height: parent.height; color: modelData.c }
                                            Text { x: 6; width: parent.width - 8; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: modelData.t; font.family: Theme.font; font.pixelSize: 12; color: Theme.ink }
                                        }
                                    }
                                    Text { visible: cellBox.evs.length > 2; text: "+" + (cellBox.evs.length - 2) + " more"; font.family: Theme.font; font.pixelSize: 12; color: Theme.haze }
                                }
                                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: { win.sel = cellBox.d; win.at = new Date(cellBox.d.getFullYear(), cellBox.d.getMonth(), 1); } }
                            }
                        }
                    }
                    Rectangle {
                        width: 280
                        height: dayCol.implicitHeight + 32
                        radius: 16
                        color: Theme.hull
                        border.color: Theme.seam2
                        Column {
                            id: dayCol
                            x: 16; y: 16
                            width: parent.width - 32
                            spacing: 0
                            Text { text: win.long(win.sel); font.family: Theme.font; font.pixelSize: 17; font.weight: Font.Bold; color: Theme.ink; bottomPadding: 10 }
                            Text { visible: win.on(win.sel).length === 0; text: "Nothing planned."; font.family: Theme.font; font.pixelSize: 14; color: Theme.haze }
                            Repeater {
                                model: win.on(win.sel)
                                delegate: EventRow { required property var modelData; ev: modelData; day: win.sel }
                            }
                            Item { width: 1; height: 12 }
                            Rectangle {
                                width: parent.width; height: 38; radius: 10
                                color: Theme.inside
                                border.color: what.activeFocus ? Theme.ink : Theme.seam2
                                TextInput {
                                    id: what
                                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                    verticalAlignment: TextInput.AlignVCenter
                                    font.family: Theme.font; font.pixelSize: 14; color: Theme.ink; clip: true
                                    Text { visible: !what.text; anchors.verticalCenter: parent.verticalCenter; text: "New event"; font: what.font; color: Theme.ash }
                                    onAccepted: if (win.add(win.sel, text, when.text)) text = ""
                                }
                            }
                            Item { width: 1; height: 8 }
                            Row {
                                width: parent.width
                                spacing: 8
                                Rectangle {
                                    width: parent.width - addBtn.width - 8; height: 38; radius: 10
                                    color: Theme.inside
                                    border.color: when.activeFocus ? Theme.ink : Theme.seam2
                                    TextInput {
                                        id: when
                                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.family: Theme.font; font.pixelSize: 14; color: Theme.ink
                                        text: "09:00"
                                        inputMask: "99:99"
                                        validator: RegularExpressionValidator { regularExpression: /^([01]\d|2[0-3]):[0-5]\d$/ }
                                    }
                                }
                                Btn { id: addBtn; text: "Add"; main: true; onClicked: if (win.add(win.sel, what.text, when.text)) what.text = "" }
                            }
                        }
                    }
                }

                // Agenda
                Column {
                    visible: win.tab === 1
                    width: parent.width
                    spacing: 8
                    Repeater {
                        id: agenda
                        model: {
                            win.version;
                            const from = win.key(win.today), out = [];
                            Object.keys(win.events).filter(k => k >= from).sort().forEach(k => {
                                const p = k.split("-"), d = new Date(+p[0], p[1] - 1, +p[2]);
                                win.on(d).forEach(e => out.push({ d: d, e: e }));
                            });
                            return out;
                        }
                        delegate: EventRow { required property var modelData; ev: modelData.e; day: modelData.d; showDay: true; boxed: true }
                    }
                    Rectangle {
                        visible: agenda.count === 0
                        width: parent.width; height: 52; radius: 16
                        color: Theme.hull; border.color: Theme.seam2
                        Text { x: 16; anchors.verticalCenter: parent.verticalCenter; text: "Go to Month and press a day to add an event."; font.family: Theme.font; font.pixelSize: 15; color: Theme.ink }
                    }
                }
            }
        }
    }
}

// The menu of the preview (.pop.mn): rows of icon, label and shortcut, lines between groups, submenus to the side.
// An item is [icon, label, action or list of items, shortcut, {on: ticked, off: greyed}] and 0 is a line.
import QtQuick
import QtQuick.Controls.Basic

Popup {
    id: m
    property var items: []
    property PopMenu child: null
    property PopMenu owner: null
    padding: 6
    margins: 6
    modal: false
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
    // the widest row sets the width
    property real widest: { let w = 0; for (let i = 0; i < rep.count; i++) { const it = rep.itemAt(i); if (it) w = Math.max(w, it.implicitWidth); } return w; }
    width: Math.max(220, widest + 12)
    implicitHeight: col.implicitHeight + 12
    enter: Transition { ParallelAnimation {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 160 }
        NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: 200; easing.type: Easing.OutCubic } } }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 100 } }
    background: Rectangle { radius: 14; color: Pal.hull3; border.color: Pal.seam3 }
    property int hot: -1
    onClosed: { if (child) child.close(); hot = -1; }

    function openAt(list, x, y) {
        items = list.filter((it, i) => it !== null && it !== undefined && it !== false);
        m.x = x; m.y = y;
        open();
    }
    function closeAll() { let r = m; while (r.owner) r = r.owner; r.close(); }
    function run(it) {
        if (typeof it[2] === "function") { closeAll(); it[2](); }
    }

    contentItem: Column {
        id: col
        width: m.availableWidth
        Repeater {
            id: rep
            model: m.items
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool line: modelData === 0
                readonly property var flags: line ? {} : (modelData[4] || {})
                readonly property bool sub: !line && typeof modelData[2] === "object" && modelData[2] !== null
                width: col.width
                implicitWidth: line ? 0 : 39 + lab.implicitWidth + (keys.text ? 26 + keys.implicitWidth : 0) + (sub ? 18 : 0) + 11 + (keys.text ? 11 : 0)
                height: line ? 11 : 34
                Rectangle { visible: row.line; x: 8; width: parent.width - 16; height: 1; y: 5; color: Pal.seam2 }
                Rectangle {
                    visible: !row.line
                    anchors.fill: parent
                    radius: 9
                    color: (ma.containsMouse || m.hot === row.index) && !row.flags.off ? Pal.seam2 : "transparent"
                }
                Item {
                    id: tick
                    visible: !row.line
                    x: 11; width: 17; height: 17
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: row.flags.off ? 0.4 : 1
                    Ico { anchors.centerIn: parent; visible: !row.line && row.modelData[0] !== "" && row.flags.on === undefined; name: row.line ? "" : row.modelData[0]; size: 17; color: Pal.haze }
                    Rectangle {
                        visible: row.flags.on !== undefined
                        anchors.fill: parent; radius: 5
                        color: row.flags.on ? Pal.ink : Pal.seam3
                        Ico { anchors.centerIn: parent; visible: !!row.flags.on; name: "check"; size: 13; stroke: 3; color: Pal.night }
                    }
                }
                Text { id: lab; visible: !row.line; x: 39; anchors.verticalCenter: parent.verticalCenter; opacity: tick.opacity
                    text: row.line ? "" : row.modelData[1]; color: Pal.ink; font.family: Pal.font; font.pixelSize: 14 }
                Text { id: keys; visible: text !== ""; anchors.right: parent.right; anchors.rightMargin: row.sub ? 29 : 11; anchors.verticalCenter: parent.verticalCenter
                    opacity: tick.opacity; text: row.line ? "" : (row.modelData[3] || ""); color: Pal.ash; font.family: Pal.font; font.pixelSize: 13 }
                Ico { visible: row.sub; anchors.right: parent.right; anchors.rightMargin: 9; name: "right"; size: 14; color: Pal.haze; anchors.verticalCenter: parent.verticalCenter }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    enabled: !row.line && !row.flags.off
                    hoverEnabled: true
                    onEntered: { m.hot = row.index; if (row.sub) subOpen.restart(); else if (m.child) m.child.close(); }
                    onClicked: row.sub ? row.openSub() : m.run(row.modelData)
                    Timer { id: subOpen; interval: 120; onTriggered: if (ma.containsMouse) row.openSub() }
                }
                function openSub() {
                    if (!m.child) {
                        const c = Qt.createComponent("PopMenu.qml");
                        m.child = c.createObject(m.parent, { owner: m });
                    }
                    const p = row.mapToItem(m.parent, row.width + 8, -6);
                    const fits = p.x + 230 < m.parent.width;
                    m.child.openAt(row.modelData[2], fits ? p.x : row.mapToItem(m.parent, 0, 0).x - 236, p.y);
                }
            }
        }
    }
}

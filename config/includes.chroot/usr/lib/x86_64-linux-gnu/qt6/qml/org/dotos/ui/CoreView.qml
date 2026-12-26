// Core: the search that the Super key opens, drawn like the preview (#core in os.css)
import QtQuick
import "Apps.js" as Apps

Rectangle {
    id: core
    // results: a KRunner (Milou) results model, or any model with the roles display, subtext, category and decoration
    property var results: null
    // draws a result's own icon when it is not one of our apps; gets "source" set
    property Component iconFallback: null
    property real maxHeight: 600
    readonly property alias query: input.text
    property int current: 0
    signal runResult(int index)
    signal launch(var app)
    signal close()

    width: 660
    height: Math.min(maxHeight, 66 + (list.count ? 1 + Math.min(list.contentHeight + 8, maxHeight - 67) : 0))
    radius: 22
    color: Theme.tint(Theme.hull3, 0.97)
    border.color: Theme.seam2
    border.width: 1
    clip: true

    function focusInput() { input.forceActiveFocus(); input.selectAll(); }
    function clear() { input.text = ""; current = 0; }

    ListModel { id: suggestions }
    Component.onCompleted: ["surf", "edu", "music", "files"].forEach(id => {
        const a = Apps.byId(id);
        suggestions.append({ display: a.name, subtext: "App", category: "Suggestions", appId: id });
    })

    readonly property bool searching: input.text.trim().length > 0
    onSearchingChanged: current = 0
    Connections {
        target: core.results
        ignoreUnknownSignals: true
        function onModelReset() { core.current = 0; }
    }

    function go() {
        if (!searching) {
            const s = suggestions.get(current);
            if (s) launch(Apps.byId(s.appId));
        } else if (list.count) {
            runResult(current);
        }
    }

    Item {
        id: head
        width: parent.width
        height: 66
        Logo {
            id: mark
            x: 20
            size: 32
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 2
        }
        TextInput {
            id: input
            anchors.left: mark.right
            anchors.leftMargin: 14
            anchors.right: parent.right
            anchors.rightMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.font
            font.pixelSize: 24
            font.letterSpacing: -0.5
            color: Theme.ink
            selectionColor: "#5d67ee"
            clip: true
            focus: true
            Text {
                text: "Core"
                visible: !input.text && !input.preeditText
                font: input.font
                color: Theme.ash
            }
            onTextChanged: if (core.results) core.results.queryString = text
            Keys.onPressed: (e) => {
                if (e.key === Qt.Key_Down || e.key === Qt.Key_Up) {
                    const n = list.count;
                    if (n) core.current = (core.current + (e.key === Qt.Key_Down ? 1 : -1) + n) % n;
                    list.positionViewAtIndex(core.current, ListView.Contain);
                    e.accepted = true;
                } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                    core.go();
                    e.accepted = true;
                } else if (e.key === Qt.Key_Escape) {
                    core.close();
                    e.accepted = true;
                }
            }
        }
    }

    Rectangle {
        anchors.top: head.bottom
        width: parent.width
        height: 1
        color: Theme.seam2
        visible: list.count > 0
    }

    ListView {
        id: list
        anchors.top: head.bottom
        anchors.topMargin: 1
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.bottomMargin: 8
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: core.searching ? core.results : suggestions
        currentIndex: core.current
        section.property: "category"
        section.delegate: Text {
            required property string section
            width: ListView.view.width
            height: 34
            leftPadding: 12
            topPadding: 12
            text: section
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Font.DemiBold
            color: Theme.ash
        }
        delegate: Rectangle {
            id: row
            required property int index
            required property var model
            readonly property var app: model.appId ? Apps.byId(model.appId) : Apps.find(model.display)
            readonly property color c: app ? app.c : Theme.ink
            readonly property bool on: index === core.current
            width: ListView.view.width
            height: 50
            radius: 13
            color: on ? Theme.tint(c, 0.22) : "transparent"

            Round {
                id: ic
                x: 9
                anchors.verticalCenter: parent.verticalCenter
                size: 36
                visible: row.app !== null
                icon: row.app ? row.app.icon : ""
                c: row.c
                on: row.app ? row.app.on : Theme.night
                filled: row.on
            }
            Rectangle {
                x: 9
                anchors.verticalCenter: parent.verticalCenter
                width: 36; height: 36; radius: 18
                visible: row.app === null
                color: row.on ? Theme.tint(Theme.ink, 0.22) : Theme.tint(Theme.ink, 0.10)
                Loader {
                    anchors.centerIn: parent
                    width: 20; height: 20
                    sourceComponent: core.iconFallback
                    onLoaded: item.source = Qt.binding(() => row.model.decoration)
                }
            }
            Text {
                id: title
                anchors.left: ic.right
                anchors.leftMargin: 13
                anchors.right: sub.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: String(row.model.display || "")
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: row.model.category === "Calculator" ? 26 : 16
                font.weight: Font.DemiBold
                color: Theme.ink
            }
            Text {
                id: sub
                anchors.right: dot.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, row.width * 0.4)
                text: String(row.model.subtext || "")
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: 14
                color: Theme.haze
            }
            Rectangle {
                id: dot
                anchors.right: parent.right
                anchors.rightMargin: row.on ? 12 : 0
                anchors.verticalCenter: parent.verticalCenter
                width: row.on ? 7 : 0; height: 7; radius: 3.5
                color: row.c
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onPositionChanged: core.current = row.index
                onClicked: { core.current = row.index; core.go(); }
            }
        }
    }
}

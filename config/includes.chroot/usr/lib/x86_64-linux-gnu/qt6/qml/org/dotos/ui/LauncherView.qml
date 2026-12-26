// The launcher that the logo at the top of the dock opens (#launcher in os.css)
import QtQuick
import "Apps.js" as Apps

Rectangle {
    id: view
    property string userName: "vagres"
    property bool live: false   // shows "Install Dotos"
    signal launch(var app)
    signal lock()
    signal restart()
    signal shutDown()

    width: 690
    height: col.implicitHeight + 48
    radius: 20
    color: Theme.night
    border.color: Theme.seam3
    border.width: 1

    function focusInput() { find.forceActiveFocus(); find.text = ""; greet.text = Apps.greeting(); }

    readonly property var shown: Apps.LIST.filter(a => (!a.live || view.live) && a.name.toLowerCase().indexOf(find.text.trim().toLowerCase()) >= 0)

    Column {
        id: col
        x: 24; y: 24
        width: parent.width - 48
        spacing: 0

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            Text { id: greet; text: Apps.greeting(); font.family: Theme.font; font.pixelSize: 34; font.weight: Font.Bold; font.letterSpacing: -1.2; color: Theme.ink }
            Text { text: "."; font: greet.font; color: Theme.ash }
        }
        Item { width: 1; height: 16 }
        Rectangle {
            width: parent.width
            height: 44
            radius: 12
            color: Theme.inside
            border.color: find.activeFocus ? Theme.ink : Theme.seam2
            border.width: 1
            Glyph { id: lens; x: 14; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 18; color: Theme.haze }
            TextInput {
                id: find
                anchors.left: lens.right; anchors.leftMargin: 10
                anchors.right: parent.right; anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.font; font.pixelSize: 16
                color: Theme.ink
                clip: true
                Text { text: "Search apps"; visible: !find.text; font: find.font; color: Theme.ash }
                Keys.onReturnPressed: if (view.shown.length) view.launch(view.shown[0])
                Keys.onEnterPressed: if (view.shown.length) view.launch(view.shown[0])
            }
        }
        Item { width: 1; height: 16 }
        Grid {
            id: doors
            width: parent.width
            readonly property int cols: Math.max(1, Math.floor((width + 10) / 122))
            readonly property real cell: (width - (cols - 1) * 10) / cols
            columns: cols
            spacing: 10
            Repeater {
                model: view.shown
                delegate: Rectangle {
                    id: door
                    required property var modelData
                    width: doors.cell
                    height: 102
                    radius: 18
                    clip: true
                    color: Theme.hull
                    border.color: Theme.seam2
                    border.width: 1
                    gradient: doorMouse.containsMouse ? glow : null
                    Gradient {
                        id: glow
                        GradientStop { position: 0.2; color: Theme.hull }
                        GradientStop { position: 1.0; color: Theme.mix(door.modelData.c, Theme.hull, 0.26) }
                    }
                    Round {
                        y: 16
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: 46
                        glyph: 20
                        amount: 0.16
                        icon: door.modelData.icon
                        c: door.modelData.c
                        on: door.modelData.on
                        filled: doorMouse.containsMouse
                    }
                    Text {
                        y: 70
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: door.modelData.name
                        font.family: Theme.font; font.pixelSize: 15; font.weight: Font.DemiBold
                        color: Theme.ink
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        x: parent.width * 0.24
                        width: parent.width * 0.52
                        height: 2
                        color: door.modelData.c
                    }
                    MouseArea { id: doorMouse; anchors.fill: parent; hoverEnabled: true; onClicked: view.launch(door.modelData) }
                }
            }
        }
        Text {
            visible: view.shown.length === 0
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            topPadding: 24; bottomPadding: 24
            text: "No app with that name."
            font.family: Theme.font; font.pixelSize: 15
            color: Theme.haze
        }
        Item { width: 1; height: 16 }
        Item {
            width: parent.width
            height: 38
            Text { anchors.verticalCenter: parent.verticalCenter; text: view.userName; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.ink }
            Row {
                anchors.right: parent.right
                spacing: 10
                Repeater {
                    model: [["Lock", "lock"], ["Restart", "rotate"], ["Shut down", "power"]]
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: label.implicitWidth + 30 + 25
                        height: 38
                        radius: 10
                        color: bm.containsMouse ? Theme.hull3 : Theme.hull2
                        border.color: bm.containsMouse ? Theme.seam3 : Theme.seam2
                        border.width: 1
                        Glyph { x: 15; anchors.verticalCenter: parent.verticalCenter; name: modelData[1]; size: 17; color: Theme.ink }
                        Text { id: label; x: 40; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold; color: Theme.ink }
                        MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; onClicked: [view.lock, view.restart, view.shutDown][index]() }
                    }
                }
            }
        }
    }
}

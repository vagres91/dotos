// The calendar that the clock opens (#cal in os.css)
import QtQuick

Item {
    id: cal
    property date shown: new Date()
    signal openCalendar()
    readonly property date today: new Date()
    width: 310
    height: col.implicitHeight + 36
    function step(by) { shown = new Date(shown.getFullYear(), shown.getMonth() + by, 1); }

    Column {
        id: col
        x: 18; y: 18
        width: parent.width - 36
        Item {
            width: parent.width; height: 34
            Text { anchors.verticalCenter: parent.verticalCenter; text: Qt.locale("en_GB").monthName(cal.shown.getMonth()) + " " + cal.shown.getFullYear(); font.family: Theme.font; font.pixelSize: 20; font.weight: Font.Bold; font.letterSpacing: -0.4; color: Theme.ink }
            Row {
                anchors.right: parent.right
                spacing: 4
                Repeater {
                    model: [["left", -1], ["right", 1]]
                    delegate: Rectangle {
                        required property var modelData
                        width: 34; height: 34; radius: 17
                        color: am.containsMouse ? Theme.seam2 : "transparent"
                        Glyph { anchors.centerIn: parent; name: modelData[0]; size: 18; color: Theme.ink }
                        MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: cal.step(modelData[1]) }
                    }
                }
            }
        }
        Item { width: 1; height: 10 }
        Grid {
            id: grid
            columns: 7
            readonly property real cell: col.width / 7
            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                delegate: Text { required property string modelData; width: grid.cell; height: grid.cell; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; font.family: Theme.font; font.pixelSize: 13; color: Theme.ash }
            }
            Repeater {
                model: 42
                delegate: Rectangle {
                    required property int index
                    readonly property date first: new Date(cal.shown.getFullYear(), cal.shown.getMonth(), 1)
                    readonly property date day: new Date(first.getFullYear(), first.getMonth(), 1 - ((first.getDay() + 6) % 7) + index)
                    readonly property bool isToday: day.toDateString() === cal.today.toDateString()
                    readonly property bool out: day.getMonth() !== cal.shown.getMonth()
                    visible: index < 35 || ((first.getDay() + 6) % 7) + new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate() > 35
                    width: grid.cell; height: grid.cell; radius: width / 2
                    color: isToday ? Theme.ink : dm.containsMouse ? Theme.seam2 : "transparent"
                    Text { anchors.centerIn: parent; text: parent.day.getDate(); font.family: Theme.font; font.pixelSize: 14; font.weight: parent.isToday ? Font.Bold : Font.Normal; color: parent.isToday ? Theme.night : parent.out ? Theme.ash : Theme.ink }
                    MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true }
                }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.seam3 }
        Item {
            width: parent.width; height: 52
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: Qt.locale("en_GB").toString(cal.today, "dddd d MMMM"); font.family: Theme.font; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.ink }
                Text { text: "Nothing planned"; font.family: Theme.font; font.pixelSize: 14; color: Theme.haze }
            }
        }
        Rectangle {
            width: parent.width; height: 38; radius: 10
            color: om.containsMouse ? Theme.hull3 : Theme.hull2
            border.color: om.containsMouse ? Theme.seam3 : Theme.seam2
            Row {
                anchors.centerIn: parent; spacing: 8
                Glyph { anchors.verticalCenter: parent.verticalCenter; name: "calendar"; size: 17; color: Theme.ink }
                Text { anchors.verticalCenter: parent.verticalCenter; text: "Open Calendar"; font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold; color: Theme.ink }
            }
            MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; onClicked: cal.openCalendar() }
        }
    }
}

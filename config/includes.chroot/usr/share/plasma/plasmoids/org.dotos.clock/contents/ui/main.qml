// The clock at the end of the top bar: "12:30  Sat 26 Dec". Click: calendar.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.dotos.ui

PlasmoidItem {
    id: root
    property date now: new Date()
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: compactRepresentation
    toolTipMainText: Qt.locale("en_GB").toString(now, "dddd d MMMM yyyy")
    toolTipSubText: ""

    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source) => disconnectSource(source)
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    compactRepresentation: MenuButton {
        Layout.minimumWidth: implicitWidth
        Layout.maximumWidth: implicitWidth
        on: root.expanded
        onClicked: root.expanded = !root.expanded
        Row {
            spacing: 9
            Text {
                text: Qt.formatTime(root.now, "HH:mm")
                font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
                color: Theme.ink
            }
            Text {
                text: Qt.locale("en_GB").toString(root.now, "ddd d MMM")
                font.family: Theme.font; font.pixelSize: 14
                color: Theme.ink
            }
        }
    }

    fullRepresentation: CalendarView {
        onOpenCalendar: { root.expanded = false; runner.connectSource(Apps.command(Apps.byId("calendar"))); }
        Layout.minimumWidth: width
        Layout.maximumWidth: width
        Layout.minimumHeight: height
        Layout.maximumHeight: height
    }
}

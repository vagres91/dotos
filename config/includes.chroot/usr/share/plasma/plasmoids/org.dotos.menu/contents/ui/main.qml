// The logo at the start of the top bar. Click: system menu. Wheel: next or previous desktop.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.sessions as Sessions
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    toolTipMainText: "Dotos"
    toolTipSubText: ""

    TaskManager.VirtualDesktopInfo { id: desktops }
    Sessions.SessionManagement { id: session }
    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source) => disconnectSource(source)
    }

    function step(by) {
        const ids = desktops.desktopIds;
        if (ids.length < 2)
            return;
        const now = ids.indexOf(desktops.currentDesktop);
        desktops.requestActivate(ids[(now + by + ids.length) % ids.length]);
    }
    function run(what) {
        root.expanded = false;
        switch (what) {
        case "lock": session.lock(); break;
        case "restart": session.requestReboot(); break;
        case "off": session.requestShutdown(); break;
        default: runner.connectSource(what);
        }
    }

    compactRepresentation: MouseArea {
        id: logo
        property int turned: 0
        hoverEnabled: true
        Layout.minimumWidth: height * 1.3
        onClicked: root.expanded = !root.expanded
        onWheel: (wheel) => {
            turned += wheel.angleDelta.y;
            while (turned >= 120) { turned -= 120; root.step(-1); }
            while (turned <= -120) { turned += 120; root.step(1); }
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.min(24, parent.height)
            height: width
            source: "dotos"
            opacity: logo.containsMouse || root.expanded ? 1 : 0.85
        }
    }

    fullRepresentation: ColumnLayout {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 13
        Layout.maximumWidth: Layout.minimumWidth
        Layout.maximumHeight: implicitHeight
        spacing: 2
        Repeater {
            model: [
                { text: "About Dotos", icon: "dotos", what: "systemsettings kcm_about-distro" },
                { text: "Settings", icon: "configure", what: "systemsettings" },
                { text: "Store", icon: "dotbase-store", what: "dotbase --app store" },
                { line: true },
                { text: "Lock", icon: "system-lock-screen", what: "lock" },
                { text: "Restart", icon: "system-reboot", what: "restart" },
                { text: "Shut down", icon: "system-shutdown", what: "off" }
            ]
            Loader {
                required property var modelData
                Layout.fillWidth: true
                sourceComponent: modelData.line ? line : entry
                Component { id: line; Kirigami.Separator {} }
                Component {
                    id: entry
                    PC3.ItemDelegate {
                        text: modelData.text
                        icon.name: modelData.icon
                        onClicked: root.run(modelData.what)
                    }
                }
            }
        }
    }
}

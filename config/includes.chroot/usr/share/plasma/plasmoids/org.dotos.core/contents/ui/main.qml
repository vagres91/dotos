// Core: the search icon in the top bar. The Super key opens it too (it provides the launcher menu).
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.milou as Milou
import org.dotos.ui

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    activationTogglesExpanded: false
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: "Core"
    toolTipSubText: "Search apps, files and settings (Super)"

    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source) => disconnectSource(source)
    }

    function toggle() {
        if (win.visible) {
            win.visible = false;
            return;
        }
        view.clear();
        const g = root.screenGeometry;
        win.x = g.x + Math.round((g.width - view.width) / 2);
        win.y = g.y + Math.round(g.height * 0.17);
        view.maxHeight = Math.round(g.height * 0.74);
        win.visible = true;
        win.requestActivate();
        view.focusInput();
    }

    Connections {
        target: Plasmoid
        function onActivated() { root.toggle(); }
    }

    fullRepresentation: MenuButton {
        Layout.minimumWidth: implicitWidth
        Layout.maximumWidth: implicitWidth
        Layout.alignment: Qt.AlignVCenter
        on: win.visible
        onClicked: root.toggle()
        Glyph { name: "search"; size: 17; color: Theme.ink }
    }

    PlasmaCore.Dialog {
        id: win
        visible: false
        location: PlasmaCore.Types.Floating
        type: PlasmaCore.Dialog.AppletPopup
        flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint
        backgroundHints: PlasmaCore.Dialog.NoBackground
        hideOnWindowDeactivate: true
        mainItem: CoreView {
            id: view
            results: Milou.ResultsModel { limit: 15 }
            iconFallback: Component { Kirigami.Icon {} }
            onClose: win.visible = false
            onLaunch: (app) => { win.visible = false; runner.connectSource(Apps.command(app)); }
            onRunResult: (i) => { win.visible = false; results.run(results.index(i, 0)); }
            Keys.onEscapePressed: win.visible = false
        }
    }
}

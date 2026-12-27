// The dock on the left, like the preview: the logo button opens the launcher,
// then the pinned apps and the open windows as round icons in their app colours.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.sessions as Sessions
import org.kde.taskmanager as TaskManager
import org.kde.kirigami as Kirigami
import org.dotos.ui

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    TaskManager.VirtualDesktopInfo { id: desktops }
    TaskManager.ActivityInfo { id: activities }
    Sessions.SessionManagement { id: session }
    property string userName: ""
    property bool live: false
    P5Support.DataSource {
        engine: "executable"
        connectedSources: ["test -x /usr/bin/calamares && echo live"]
        onNewData: (source, data) => { root.live = (data["stdout"] || "").trim() === "live"; disconnectSource(source); }
    }
    P5Support.DataSource {
        id: whoami
        engine: "executable"
        connectedSources: ["id -un"]
        onNewData: (source, data) => { root.userName = (data["stdout"] || "").trim(); disconnectSource(source); }
    }
    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source) => disconnectSource(source)
    }

    TaskManager.TasksModel {
        id: taskModel
        groupMode: TaskManager.TasksModel.GroupApplications
        groupInline: false
        separateLaunchers: false
        hideActivatedLaunchers: true
        sortMode: TaskManager.TasksModel.SortManual
        launchInPlace: true
        filterByVirtualDesktop: true
        virtualDesktop: desktops.currentDesktop
        activity: activities.currentActivity
        filterByActivity: true
        // Like Plasma's own task manager: fill the pins once at start, and only then
        // hand the model to the dock. A binding here let an early empty list get
        // written back to the config, which left the dock with no pins.
        onLauncherListChanged: if (root.ready) Plasmoid.configuration.launchers = launcherList
        Component.onCompleted: {
            launcherList = Plasmoid.configuration.launchers;
            root.ready = true;
        }
    }
    property bool ready: false
    // One line in the journal so a VM test can tell why the dock looks the way it does
    Timer {
        interval: 8000; running: true
        onTriggered: console.log("dotos dock: rows=" + taskModel.count + " ready=" + root.ready
            + " launchers=" + taskModel.launcherList.join(";") + " config=" + Plasmoid.configuration.launchers
            + " size=" + root.width + "x" + root.height + " dock=" + root.dockHeight)
    }
    property real dockHeight: 0
    property Item dockItem: null   // the DockView, which lives inside fullRepresentation
    Connections {
        target: Plasmoid.configuration
        function onLaunchersChanged() {
            if (taskModel.launcherList.join() !== Plasmoid.configuration.launchers.join())
                taskModel.launcherList = Plasmoid.configuration.launchers;
        }
    }

    function click(i) {
        const idx = taskModel.makeModelIndex(i);
        const isWindow = taskModel.data(idx, TaskManager.AbstractTasksModel.IsWindow);
        const isActive = taskModel.data(idx, TaskManager.AbstractTasksModel.IsActive);
        if (isWindow && isActive)
            taskModel.requestToggleMinimized(idx);
        else
            taskModel.requestActivate(idx);
    }

    Component { id: menuComponent; PlasmaExtras.Menu { placement: PlasmaExtras.Menu.RightPosedTopAlignedPopup } }
    Component { id: itemComponent; PlasmaExtras.MenuItem {} }
    function taskMenu(i, item) {
        const idx = taskModel.makeModelIndex(i);
        const url = taskModel.data(idx, TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon);
        const pinned = url && taskModel.launcherPosition(url) >= 0;
        const isWindow = taskModel.data(idx, TaskManager.AbstractTasksModel.IsWindow);
        const m = menuComponent.createObject(root, { visualParent: item });
        const add = (text, icon, fn) => { const mi = itemComponent.createObject(m, { text: text, icon: icon }); mi.clicked.connect(fn); m.addMenuItem(mi); };
        add("New window", "window-new", () => taskModel.requestNewInstance(idx));
        if (url) add(pinned ? "Unpin from dock" : "Pin to dock", pinned ? "window-unpin" : "window-pin",
                     () => pinned ? taskModel.requestRemoveLauncher(url) : taskModel.requestAddLauncher(url));
        if (isWindow) add("Close", "window-close", () => taskModel.requestClose(idx));
        m.statusChanged.connect(() => { if (m.status === PlasmaExtras.Menu.Closed) m.destroy(); });
        m.openRelative();
    }

    function toggleLauncher() {
        if (win.visible) { win.visible = false; return; }
        const g = root.screenGeometry;
        const d = root.dockItem;
        const p = d ? d.mapToGlobal(d.width, 0) : Qt.point(g.x + 74, g.y);
        win.x = Math.round(p.x + 10);
        win.y = Math.round(g.y + 44 + Math.max(0, (g.height - 54 - launcher.height) / 2));
        win.visible = true;
        win.requestActivate();
        launcher.focusInput();
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 74
        Layout.preferredWidth: 74
        Layout.minimumHeight: dock.height
        Layout.preferredHeight: dock.height
        Layout.maximumHeight: Infinity
        Layout.fillHeight: true
        DockView {
            id: dock
            onHeightChanged: root.dockHeight = height
            Component.onCompleted: root.dockItem = dock
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            tasks: root.ready ? taskModel : null
            startOpen: win.visible
            iconFallback: Component { Kirigami.Icon {} }
            onStartClicked: root.toggleLauncher()
            onTaskClicked: (i) => root.click(i)
            onTaskMenu: (i, item) => root.taskMenu(i, item)
        }
    }

    PlasmaCore.Dialog {
        id: win
        visible: false
        location: PlasmaCore.Types.Floating
        type: PlasmaCore.Dialog.AppletPopup
        flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint
        backgroundHints: PlasmaCore.Dialog.NoBackground
        hideOnWindowDeactivate: true
        mainItem: LauncherView {
            id: launcher
            userName: root.userName
            live: root.live
            Keys.onEscapePressed: win.visible = false
            onLaunch: (app) => { win.visible = false; runner.connectSource(Apps.command(app)); }
            onLock: { win.visible = false; session.lock(); }
            onRestart: { win.visible = false; session.requestReboot(); }
            onShutDown: { win.visible = false; session.requestShutdown(); }
        }
    }
}

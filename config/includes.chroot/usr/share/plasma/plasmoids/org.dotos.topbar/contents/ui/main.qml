// The left side of the top bar, like the preview (#menus in os.css):
// the logo (system menu; the wheel switches desktops), the app name in bold, and the app menus.
// When the app has its own menu, KDE's global menu (the next widget) shows it instead of ours.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.sessions as Sessions
import org.kde.taskmanager as TaskManager
import org.dotos.ui

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    TaskManager.VirtualDesktopInfo { id: desktops }
    TaskManager.ActivityInfo { id: activities }
    Sessions.SessionManagement { id: session }
    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source) => disconnectSource(source)
    }
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: true
        virtualDesktop: desktops.currentDesktop
        activity: activities.currentActivity
        filterByActivity: true
        onActiveTaskChanged: root.refresh()
        onDataChanged: root.refresh()
        onRowsRemoved: root.refresh()
    }

    // the active window: its index, name and app
    property var active: null
    property string appName: ""
    property string appId: ""
    readonly property var app: Apps.find(appId) || Apps.find(appName)
    function refresh() {
        const i = tasks.activeTask;
        const ok = i && i.valid && tasks.data(i, TaskManager.AbstractTasksModel.IsWindow) && tasks.data(i, TaskManager.AbstractTasksModel.IsActive);
        active = ok ? i : null;
        appName = ok ? (tasks.data(i, TaskManager.AbstractTasksModel.AppName) || "") : "";
        appId = ok ? (tasks.data(i, TaskManager.AbstractTasksModel.AppId) || "") : "";
    }
    Component.onCompleted: refresh()

    Loader { id: probe; source: "MenuProbe.qml" }
    readonly property bool appHasMenu: probe.item ? probe.item.available : false

    function step(by) {
        const ids = desktops.desktopIds;
        if (ids.length < 2)
            return;
        const now = ids.indexOf(desktops.currentDesktop);
        const next = now + by;
        if (next >= 0 && next < ids.length)
            desktops.requestActivate(ids[next]);
    }
    function run(cmd) { runner.connectSource(cmd); }
    function open(id) { run(Apps.command(Apps.byId(id))); }

    // Each menu is a list of [icon, text, action] or "-" for a line
    function menus() {
        const sys = [["dotos", "About Dotos", () => run("systemsettings kcm_about-distro")],
                     ["configure", "Settings", () => open("settings")],
                     ["dotbase-store", "Store", () => open("store")], "-",
                     ["system-lock-screen", "Lock", () => session.lock()],
                     ["system-reboot", "Restart", () => session.requestReboot()],
                     ["system-shutdown", "Shut down", () => session.requestShutdown()]];
        const help = ["Help", [["search", "Search with Core   Super", () => run("dbus-send --session --type=method_call --dest=org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu")]]];
        if (!active)
            return [["", sys], ["Desktop", [["folder", "Open Files", () => open("files")], ["utilities-terminal", "Open Terminal", () => open("term")]]], help];
        const w = active;
        const name = appName || "App";
        const list = [["", sys],
                      [name, [...(app && !app.sys ? [["dotbase-store", "Show " + name + " in Store", () => open("store")]] : []),
                              ["window-close", "Quit " + name, () => tasks.requestClose(w)]]]];
        if (appHasMenu)
            return list;
        const moves = desktops.desktopIds.map((id, k) => ["", "Move to Desktop " + (k + 1), () => tasks.requestVirtualDesktops(w, [id])]);
        return [...list,
                ["File", [["folder", "Open Files", () => open("files")], "-", ["window-close", "Close window", () => tasks.requestClose(w)]]],
                ["Window", [["window-minimize", "Minimize", () => tasks.requestToggleMinimized(w)],
                            ["window-maximize", "Maximize", () => tasks.requestToggleMaximized(w)], "-", ...moves]],
                help];
    }

    Component { id: menuComponent; PlasmaExtras.Menu { placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup } }
    Component { id: itemComponent; PlasmaExtras.MenuItem {} }
    property var openMenu: null
    property int openIndex: -1
    function drop(index, button) {
        if (openMenu) {
            openMenu.close();
            openMenu.destroy();
            openMenu = null;
            if (openIndex === index) { openIndex = -1; return; }
        }
        const spec = menus()[index];
        if (!spec) return;
        const m = menuComponent.createObject(root, { visualParent: button });
        spec[1].forEach(it => {
            const mi = it === "-" ? itemComponent.createObject(m, { separator: true })
                                  : itemComponent.createObject(m, { text: it[1], icon: it[0] });
            if (it !== "-") mi.clicked.connect(it[2]);
            m.addMenuItem(mi);
        });
        m.statusChanged.connect(() => {
            if (m.status === PlasmaExtras.Menu.Closed && openMenu === m) { openIndex = -1; openMenu = null; }
        });
        openMenu = m;
        openIndex = index;
        m.openRelative();
    }

    fullRepresentation: RowLayout {
        id: bar
        spacing: 0
        Layout.minimumWidth: implicitWidth
        Layout.maximumWidth: implicitWidth
        Repeater {
            model: {
                root.active; root.appName; root.appHasMenu; desktops.desktopIds;
                return root.menus().map(m => m[0]);
            }
            delegate: MenuButton {
                id: b
                required property int index
                required property string modelData
                Layout.alignment: Qt.AlignVCenter
                text: index === 0 ? "" : modelData
                bold: index === 1
                on: root.openIndex === index
                onClicked: root.drop(index, b)
                onWheel: (w) => {
                    if (index !== 0) return;
                    turned += w.angleDelta.y;
                    while (turned >= 120) { turned -= 120; root.step(-1); }
                    while (turned <= -120) { turned += 120; root.step(1); }
                }
                property int turned: 0
                Logo { visible: b.index === 0; size: b.index === 0 ? 22 : 0; y: 2 }
            }
        }
    }
}

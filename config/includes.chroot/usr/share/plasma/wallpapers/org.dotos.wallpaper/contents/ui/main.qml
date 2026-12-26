// The Dotos wallpapers that move. Drawn on a 1600 x 1000 picture that covers the screen.
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import org.dotos.ui

WallpaperItem {
    id: root

    // Pause while a maximized or full-screen window hides the wallpaper, and when animations are off.
    readonly property bool moving: configuration.Moving && !covered && Kirigami.Units.longDuration > 1
    property bool covered: false

    TaskManager.VirtualDesktopInfo { id: desktops }
    TaskManager.ActivityInfo { id: activities }
    TaskManager.TasksModel {
        id: tasks
        filterByVirtualDesktop: true
        filterByActivity: true
        virtualDesktop: desktops.currentDesktop
        activity: activities.currentActivity
        groupMode: TaskManager.TasksModel.GroupDisabled
        onDataChanged: check.restart()
        onCountChanged: check.restart()
    }
    Timer {
        id: check
        interval: 200
        onTriggered: {
            for (let i = 0; i < tasks.count; i++) {
                const t = tasks.index(i, 0);
                if (tasks.data(t, TaskManager.AbstractTasksModel.IsMinimized))
                    continue;
                if (tasks.data(t, TaskManager.AbstractTasksModel.IsMaximized) || tasks.data(t, TaskManager.AbstractTasksModel.IsFullScreen)) {
                    root.covered = true;
                    return;
                }
            }
            root.covered = false;
        }
    }

    Component { id: orbit; Orbit {} }
    Component { id: door; Door {} }

    Rectangle {
        anchors.fill: parent
        color: "#0a0b0f"
        clip: true

        Item {
            width: 1600
            height: 1000
            anchors.centerIn: parent
            scale: Math.max(root.width / 1600, root.height / 1000)

            Loader {
                anchors.fill: parent
                sourceComponent: root.configuration.Scene === "door" ? door : orbit
                onLoaded: item.moving = Qt.binding(() => root.moving)
            }
        }
    }
}

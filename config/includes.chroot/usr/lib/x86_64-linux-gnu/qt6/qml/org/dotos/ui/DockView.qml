// The dock on the left, drawn like the preview (#panel, #start, #tasks in os.css)
import QtQuick
import "Apps.js" as Apps

Rectangle {
    id: dock
    // tasks: a TaskManager tasks model (or any model with AppId, LauncherUrlWithoutIcon, AppName, IsWindow, IsActive, decoration)
    property var tasks: null
    property Component iconFallback: null
    property bool startOpen: false
    signal startClicked()
    signal taskClicked(int index)
    signal taskMenu(int index, Item item)

    width: 64
    height: col.implicitHeight + 20
    radius: 18
    color: Theme.glass
    border.color: Theme.seam2
    border.width: 1

    Column {
        id: col
        y: 10
        width: parent.width
        spacing: 0

        Rectangle {
            id: start
            anchors.horizontalCenter: parent.horizontalCenter
            width: 42; height: 42; radius: 21
            color: Theme.ink
            scale: startMouse.containsMouse || dock.startOpen ? 1.05 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }
            Logo {
                dark: true
                size: 27
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 2
            }
            MouseArea {
                id: startMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: dock.startClicked()
            }
        }
        Item { width: 1; height: 6 }
        Repeater {
            model: dock.tasks
            delegate: Item {
                id: task
                required property int index
                required property var model
                readonly property var app: Apps.find(model.AppId) || Apps.find(String(model.LauncherUrlWithoutIcon || "")) || Apps.find(model.AppName)
                readonly property color c: app ? app.c : Theme.ink
                readonly property bool running: model.IsWindow === true
                readonly property bool active: model.IsActive === true
                anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
                width: 44
                height: 52

                Rectangle {
                    id: face
                    anchors.centerIn: parent
                    width: 40; height: 40; radius: 20
                    color: task.active ? Theme.tint(task.c, 0.22) : mouse.containsMouse ? Theme.tint(task.c, 0.14) : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Glyph {
                        anchors.centerIn: parent
                        visible: task.app !== null
                        name: task.app ? task.app.icon : ""
                        color: task.c
                        size: 20
                    }
                    Loader {
                        anchors.centerIn: parent
                        width: 26; height: 26
                        active: task.app === null
                        sourceComponent: dock.iconFallback
                        onLoaded: item.source = Qt.binding(() => task.model.decoration)
                    }
                }
                Rectangle {
                    x: -8
                    y: (parent.height - height) / 2
                    width: 6; height: 6; radius: 3
                    color: task.c
                    visible: task.running
                    opacity: task.active ? 1 : 0.55
                    scale: task.active ? 1 : 0.8
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: (e) => e.button === Qt.RightButton ? dock.taskMenu(task.index, task) : dock.taskClicked(task.index)
                }
            }
        }
    }
}

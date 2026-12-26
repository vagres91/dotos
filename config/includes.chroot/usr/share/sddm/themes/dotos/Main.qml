// The Dotos login screen, like the preview (#s-login in os.css)
import QtQuick
import org.dotos.ui

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: Theme.night
    property date now: new Date()
    property bool failed: false

    // The first user on the computer (on the live system: dotos)
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    function role(r) { return userModel.data(userModel.index(userIndex, 0), r); }
    readonly property string userName: userModel.count > 0 ? (role(Qt.UserRole + 1) || userModel.lastUser) : userModel.lastUser
    readonly property string realName: userModel.count > 0 ? (role(Qt.UserRole + 2) || userName) : userName

    function login() { sddm.login(userName, pw.text, sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0); }

    Connections {
        target: sddm
        function onLoginFailed() { root.failed = true; pw.text = ""; pw.forceActiveFocus(); }
        function onLoginSucceeded() { root.failed = false; }
    }

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // The dot of the logo follows the pointer
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onPositionChanged: (m) => eye.pointer = eye.mapFromItem(root, m.x, m.y)
        onExited: eye.pointer = null
    }

    // Wallpaper: the moving Orbit, covering the screen
    Item {
        anchors.fill: parent
        clip: true
        Item {
            width: 1600; height: 1000
            anchors.centerIn: parent
            scale: Math.max(root.width / 1600, root.height / 1000)
            Orbit { anchors.fill: parent; moving: true }
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.09
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "HH:mm")
            font.family: Theme.font
            readonly property real size: Math.max(60, Math.min(124, root.width * 0.12))
            font.pixelSize: size
            font.weight: Font.Bold
            font.letterSpacing: -size * 0.05
            color: Theme.ink
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.locale("en_GB").toString(root.now, "dddd d MMMM")
            font.family: Theme.font; font.pixelSize: 17
            color: Theme.haze
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.height * 0.13
        spacing: 10
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 76; height: 76; radius: 38
            color: Theme.hull2
            border.color: Theme.seam3
            border.width: 1
            EyeLogo { id: eye; size: 48; color: Theme.ink; anchors.centerIn: parent }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.realName
            font.family: Theme.font; font.pixelSize: 21; font.weight: Font.Bold
            color: Theme.ink
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(290, root.width * 0.8); height: 50; radius: 24
            color: Theme.glass
            border.color: root.failed ? "#ed5451" : pw.activeFocus ? Theme.ink : Theme.seam3
            TextInput {
                id: pw
                anchors.left: parent.left; anchors.leftMargin: 18
                anchors.right: go.left; anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.font; font.pixelSize: 16
                color: Theme.ink
                echoMode: TextInput.Password
                passwordCharacter: "•"
                clip: true
                focus: true
                Text { visible: !pw.text; text: config.placeholder || "Password"; font: pw.font; color: Theme.ash }
                onAccepted: root.login()
                Component.onCompleted: forceActiveFocus()
            }
            Rectangle {
                id: go
                anchors.right: parent.right; anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: 40; height: 40; radius: 20
                color: Theme.ink
                Glyph { anchors.centerIn: parent; name: "right"; size: 20; color: Theme.night }
                MouseArea { anchors.fill: parent; onClicked: root.login() }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: text !== ""
            text: root.failed ? "That password did not work. Try again." : config.note
            font.family: Theme.font; font.pixelSize: 14
            color: Theme.haze
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        spacing: 8
        Repeater {
            model: [["Restart", "rotate", () => sddm.reboot(), sddm.canReboot], ["Shut down", "power", () => sddm.powerOff(), sddm.canPowerOff]]
            delegate: Rectangle {
                required property var modelData
                visible: modelData[3]
                width: cl.implicitWidth + 28 + 24; height: 38; radius: 10
                color: cm.containsMouse ? Theme.glass : "transparent"
                Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; name: modelData[1]; size: 16; color: cm.containsMouse ? Theme.ink : Theme.haze }
                Text { id: cl; x: 38; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; font.family: Theme.font; font.pixelSize: 14; color: cm.containsMouse ? Theme.ink : Theme.haze }
                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: modelData[2]() }
            }
        }
    }
}

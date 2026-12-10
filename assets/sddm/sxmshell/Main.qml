import QtQuick
import QtQuick.Effects

// SxMshell's lock screen, as SDDM's login screen. SDDM provides `sddm`
// (login, power), `userModel`, `sessionModel` and `config` (theme.conf);
// the password goes to SDDM, which hands it to PAM.
Rectangle {
    id: root

    readonly property color bg: config.bg
    readonly property color fg: config.fg
    readonly property color dim: config.dim
    readonly property color accent: config.accent
    readonly property string sans: config.font || "sans-serif"
    readonly property string mono: config.monoFont || "monospace"

    property int userIndex: Math.max(0, userModel.lastIndex)
    property int sessionIndex: Math.max(0, sessionModel.lastIndex)
    property bool busy: false
    property bool failed: false
    property date now: new Date()

    function tint(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
    width: 1920
    height: 1080
    color: bg

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false;
            root.failed = true;
            password.text = "";
            password.forceActiveFocus();
            shake.restart();
        }
        function onLoginSucceeded() {
            root.busy = false;
        }
    }

    Image {
        anchors.fill: parent
        source: config.background || ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    // The same scrim the lock screen draws over the wallpaper.
    Rectangle {
        anchors.fill: parent
        color: root.tint(root.bg, 0.62)
    }

    // Hidden: one item per user and session, to read their roles by name.
    Repeater {
        id: users
        model: userModel
        delegate: Item {
            required property string name
            required property string realName
            required property string icon
            readonly property string login: name
            readonly property string shown: realName || name
            readonly property string photo: icon
        }
    }
    Repeater {
        id: sessions
        model: sessionModel
        delegate: Item {
            required property string name
            readonly property string label: name
        }
    }
    readonly property Item user: users.count > 0 ? users.itemAt(userIndex) : null
    readonly property Item session: sessions.count > 0 ? sessions.itemAt(sessionIndex) : null
    readonly property string userLogin: user ? user.login : userModel.lastUser
    readonly property string userShown: user ? user.shown : userModel.lastUser
    readonly property string userPhoto: user ? user.photo : ""
    readonly property string sessionName: session ? session.label : ""

    function login() {
        if (busy || password.text === "")
            return;
        busy = true;
        failed = false;
        sddm.login(userLogin, password.text, sessionIndex);
    }

    Text {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 32
        text: sddm.hostName || ""
        color: root.dim
        font.family: root.mono
        font.pixelSize: 13
    }

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -40
        spacing: 0

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "HH:mm")
            color: root.fg
            font.family: root.sans
            font.pixelSize: 112
            font.features: ({ "tnum": 1 })
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(root.now, "dddd d MMMM").toLowerCase()
            color: root.dim
            font.family: root.mono
            font.pixelSize: 14
        }

        Item {
            width: 1
            height: 72
        }

        // Photo, or the first letter on a disc.
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 72
            height: 72
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: root.tint(root.fg, 0.08)
                border.width: 1
                border.color: root.tint(root.fg, 0.12)
                Text {
                    anchors.centerIn: parent
                    visible: photo.status !== Image.Ready
                    text: (root.userShown || "?").charAt(0).toUpperCase()
                    color: root.fg
                    font.family: root.sans
                    font.pixelSize: 28
                }
            }
            Image {
                id: photo
                anchors.fill: parent
                source: root.userPhoto ? "file://" + root.userPhoto : ""
                sourceSize: Qt.size(144, 144)
                fillMode: Image.PreserveAspectCrop
                visible: false
            }
            Rectangle {
                id: mask
                anchors.fill: parent
                radius: width / 2
                visible: false
                layer.enabled: true
            }
            MultiEffect {
                anchors.fill: parent
                visible: photo.status === Image.Ready
                source: photo
                maskEnabled: true
                maskSource: mask
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 8
            text: root.userShown
            color: root.fg
            font.family: root.sans
            font.pixelSize: 15
            font.weight: Font.Medium
            // More than one account: click the name for the next.
            MouseArea {
                anchors.fill: parent
                enabled: userModel.count > 1
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.userIndex = (root.userIndex + 1) % userModel.count
            }
        }

        Item {
            width: 1
            height: 20
        }

        Rectangle {
            id: field
            anchors.horizontalCenter: parent.horizontalCenter
            width: 300
            height: 44
            radius: 14
            color: root.tint(root.fg, 0.06)
            border.width: 1
            border.color: root.failed ? root.tint(root.accent, 0.7) : password.activeFocus ? root.tint(root.fg, 0.18) : root.tint(root.fg, 0.08)
            transform: Translate {
                id: nudge
            }

            TextInput {
                id: password
                objectName: "password"
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                passwordCharacter: "•"
                color: root.fg
                font.family: root.mono
                font.pixelSize: 15
                font.letterSpacing: 2
                focus: true
                enabled: !root.busy
                Component.onCompleted: forceActiveFocus()
                onTextChanged: if (text !== "")
                    root.failed = false
                Keys.onReturnPressed: root.login()
                Keys.onEnterPressed: root.login()
                Keys.onEscapePressed: text = ""
            }
            Text {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                visible: password.text === ""
                text: root.busy ? "Checking" : root.failed ? "Wrong password" : "Password"
                color: root.failed ? root.accent : root.dim
                font.family: root.sans
                font.pixelSize: 14
            }

            SequentialAnimation {
                id: shake
                NumberAnimation {
                    target: nudge
                    property: "x"
                    to: 10
                    duration: 50
                }
                NumberAnimation {
                    target: nudge
                    property: "x"
                    to: 0
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    // Bottom left: the session (click for the next one).
    Text {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 32
        text: "session  " + root.sessionName.toLowerCase()
        color: sessionArea.containsMouse ? root.fg : root.dim
        font.family: root.mono
        font.pixelSize: 12
        MouseArea {
            id: sessionArea
            anchors.fill: parent
            hoverEnabled: true
            enabled: sessionModel.count > 1
            cursorShape: Qt.PointingHandCursor
            onClicked: root.sessionIndex = (root.sessionIndex + 1) % sessionModel.count
        }
    }

    // Bottom right: suspend, restart, power off.
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 32
        spacing: 20
        Repeater {
            model: [
                { label: "suspend", ok: sddm.canSuspend, run: () => sddm.suspend() },
                { label: "restart", ok: sddm.canReboot, run: () => sddm.reboot() },
                { label: "power off", ok: sddm.canPowerOff, run: () => sddm.powerOff() }
            ]
            Text {
                required property var modelData
                visible: modelData.ok
                text: modelData.label
                color: power.containsMouse ? root.fg : root.dim
                font.family: root.mono
                font.pixelSize: 12
                MouseArea {
                    id: power
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: parent.modelData.run()
                }
            }
        }
    }
}

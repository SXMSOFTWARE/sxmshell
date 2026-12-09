import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.components.icons
import qs.components.identity
import qs.services
import qs.themes
import "../../../core/Utils.js" as Utils

// User, uptime, lock and the power menu. Destructive actions need a second
// click to confirm.
ColumnLayout {
    id: root

    property bool powerOpen: false
    property string confirm: ""

    spacing: Theme.spacing.sm

    function act(id, fn) {
        if (confirm === id) {
            confirm = "";
            fn();
        } else {
            confirm = id;
            confirmReset.restart();
        }
    }

    Timer {
        id: confirmReset
        interval: 3000
        onTriggered: root.confirm = ""
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.md

        Rectangle {
            Layout.preferredWidth: 46
            Layout.preferredHeight: 46
            radius: 23
            color: Theme.colors.primaryContainer
            clip: true

            StyledText {
                anchors.centerIn: parent
                visible: avatar.status !== Image.Ready
                text: Session.user.charAt(0).toUpperCase()
                font.pixelSize: Theme.font.headline
                font.weight: Font.Bold
                color: Theme.colors.onPrimaryContainer
            }
            Image {
                id: avatar
                anchors.fill: parent
                source: Config.session.avatar !== "" ? "file://" + Config.session.avatar : ""
                fillMode: Image.PreserveAspectCrop
                visible: status === Image.Ready
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                text: Session.user
                font.pixelSize: Theme.font.title
                font.weight: Font.DemiBold
            }
            StyledText {
                text: "Up " + Utils.formatDuration(SystemUsage.uptime) + "  ·  " + Time.format("dddd, d MMMM")
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
            }
        }

        IconButton {
            icon: "lock"
            cat: "lock"
            tooltip: "Lock"
            baseColor: Theme.colors.surfaceContainerHigh
            onClicked: Session.lock()
        }
        IconButton {
            icon: "power_settings_new"
            cat: "power"
            tooltip: "Power"
            toggled: root.powerOpen
            baseColor: Theme.colors.surfaceContainerHigh
            onClicked: root.powerOpen = !root.powerOpen
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: root.powerOpen
        spacing: Theme.spacing.sm

        Repeater {
            model: [
                { id: "suspend", icon: "bedtime", cat: "sleep", label: "Sleep" },
                { id: "logout", icon: "logout", cat: "", label: "Log out" },
                { id: "reboot", icon: "restart_alt", cat: "", label: "Restart" },
                { id: "poweroff", icon: "power_settings_new", cat: "power", label: "Shut down" }
            ]

            Rectangle {
                id: action

                required property var modelData
                readonly property bool confirming: root.confirm === modelData.id

                Layout.fillWidth: true
                Layout.preferredHeight: 62
                radius: Theme.shape.medium
                color: confirming ? Theme.colors.errorContainer : Theme.colors.surfaceContainerHigh

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.anim.fast
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    IdentityIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        cat: action.modelData.cat
                        material: action.modelData.icon
                        size: 20
                        color: action.confirming ? Theme.colors.onErrorContainer : Theme.colors.onSurface
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: action.confirming ? "Confirm?" : action.modelData.label
                        font.pixelSize: Theme.font.small
                        color: action.confirming ? Theme.colors.onErrorContainer : Theme.colors.onSurfaceVariant
                    }
                }

                StateLayer {
                    onClicked: {
                        const fns = {
                            suspend: Session.suspend,
                            logout: Session.logout,
                            reboot: Session.reboot,
                            poweroff: Session.poweroff
                        };
                        root.act(action.modelData.id, fns[action.modelData.id]);
                    }
                }
            }
        }
    }
}

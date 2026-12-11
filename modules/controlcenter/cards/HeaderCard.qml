import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.components.mascot
import qs.services
import qs.themes
import "../../../core/Utils.js" as Utils

// The fetch block: the cat beside user@host and what an Arch user checks
// first (distro, kernel, packages, pending updates, uptime). Lock and the
// power menu sit on the right; destructive actions need a second click.
ColumnLayout {
    id: root

    property bool powerOpen: false
    // Uptime is read only while the control center is open.
    property Hold hold: Hold {
        target: SystemUsage
        active: ShellState.controlCenterOpen
    }
    property string confirm: ""

    spacing: Theme.spacing.md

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
        spacing: Theme.spacing.lg

        // Profile photo; the cat when there is none.
        Avatar {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: Theme.spacing.xs
            size: 64
            mood: CatMoments.mood

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.openSettings("account")
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: 0

            Row {
                Layout.bottomMargin: Theme.spacing.xs
                FetchText {
                    text: Session.user
                    color: Theme.colors.onSurface
                    font.weight: Font.Medium
                }
                FetchText {
                    text: "@"
                    color: Theme.colors.outline
                }
                FetchText {
                    text: SystemInfo.host || "localhost"
                    color: Theme.colors.onSurface
                    font.weight: Font.Medium
                }
            }
            FetchLine {
                key: "os"
                value: SystemInfo.distro || "Linux"
            }
            FetchLine {
                key: "kernel"
                value: SystemInfo.kernel
            }
            FetchLine {
                key: "pkgs"
                value: SystemInfo.packages > 0 ? SystemInfo.packages + " (pacman)" : "n/a"
            }
            FetchLine {
                visible: Config.system.updates.enabled
                key: "updates"
                value: Updates.checking && Updates.count < 0 ? "checking" : Updates.label
                emphasis: Updates.count > 0
                link: Updates.count > 0
                linkTip: "Show the updates and the Arch news"
                onActivated: ShellState.toggleUpdates()
            }
            FetchLine {
                key: "uptime"
                value: Utils.formatDuration(SystemUsage.uptime)
            }
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignTop
            spacing: Theme.spacing.xs

            IconButton {
                icon: "lock"
                size: Theme.size.controlSm
                iconSize: 18
                tooltip: I18n.t("Lock")
                onClicked: Session.lock()
            }
            IconButton {
                icon: "power_settings_new"
                size: Theme.size.controlSm
                iconSize: 18
                tooltip: I18n.t("Power")
                toggled: root.powerOpen
                onClicked: root.powerOpen = !root.powerOpen
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: root.powerOpen
        spacing: Theme.spacing.sm

        Repeater {
            model: [
                { id: "suspend", icon: "bedtime", label: I18n.t("Sleep") },
                { id: "logout", icon: "logout", label: I18n.t("Log out") },
                { id: "reboot", icon: "restart_alt", label: I18n.t("Restart") },
                { id: "poweroff", icon: "power_settings_new", label: I18n.t("Shut down") }
            ]

            Rectangle {
                id: action

                required property var modelData
                readonly property bool confirming: root.confirm === modelData.id

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 52
                radius: Theme.shape.medium
                color: confirming ? Theme.colors.errorContainer : Theme.colors.surfaceContainer
                border.width: 1
                border.color: Theme.hairline(0.06)

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.anim.fast
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: Theme.spacing.xs
                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        icon: action.modelData.icon
                        size: 18
                        color: action.confirming ? Theme.colors.onErrorContainer : Theme.colors.onSurfaceVariant
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: action.confirming ? I18n.t("Again to confirm") : action.modelData.label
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

    component FetchText: Text {
        font.family: Theme.font.mono
        font.pixelSize: Theme.font.label
        color: Theme.colors.onSurfaceVariant
    }

    component FetchLine: Item {
        id: line

        property string key
        property string value
        property bool emphasis: false
        property bool link: false
        property string linkTip: ""
        signal activated

        Layout.fillWidth: true
        implicitHeight: 18

        FetchText {
            id: keyText
            width: 64
            text: line.key
            color: Theme.colors.outline
        }
        FetchText {
            anchors.left: keyText.right
            anchors.right: parent.right
            text: line.value
            elide: Text.ElideRight
            color: line.emphasis ? Theme.colors.accent : Theme.colors.onSurfaceVariant
            font.underline: line.link && linkArea.containsMouse
        }
        MouseArea {
            id: linkArea
            anchors.fill: parent
            enabled: line.link
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: line.activated()
        }
        Tooltip {
            text: line.linkTip
            target: linkArea
        }
    }
}

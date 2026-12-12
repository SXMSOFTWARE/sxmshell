pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import qs.components
import qs.components.identity
import qs.config
import qs.services
import qs.themes
import qs.core
import "../../core/Utils.js" as U

// One notification. Used for popups and in the control-center history.
Rectangle {
    id: root

    property var notification
    property bool compact: false
    property bool popup: false
    readonly property bool critical: notification?.urgency === NotificationUrgency.Critical
    readonly property string appIconSource: {
        const n = notification;
        if (!n)
            return "";
        if (n.image)
            return n.image;
        if (n.appIcon)
            return n.appIcon.startsWith("/") ? "file://" + n.appIcon : n.appIcon.includes("://") ? n.appIcon : Quickshell.iconPath(n.appIcon, true);
        return "";
    }
    property alias hovered: hover.hovered

    signal expired

    // Leaving: slides out (towards leaveTo: 1 right, -1 left) and fades,
    // then does what was asked; others move up after.
    property int leaveTo: 1
    property bool leaving: false
    function leave(then) {
        if (leaving)
            return;
        if (!Theme.anim.enabled) {
            then();
            return;
        }
        leaving = true;
        leaveAnim.then = then;
        leaveAnim.start();
    }
    transform: Translate {
        id: slide
    }
    ParallelAnimation {
        id: leaveAnim
        property var then: null
        NumberAnimation {
            target: slide
            property: "x"
            to: root.leaveTo * Math.min(root.width * 0.5, 160)
            duration: Theme.anim.exit
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.anim.exitCurve
        }
        NumberAnimation {
            target: root
            property: "opacity"
            to: 0
            duration: Theme.anim.exit
        }
        onFinished: {
            const f = then;
            then = null;
            if (f)
                f();
        }
    }

    implicitHeight: layout.implicitHeight + Theme.spacing.md * 2
    radius: Theme.shape.large
    color: popup ? Theme.colors.popup : Theme.colors.surfaceContainer
    GlassRim {
        radius: parent.radius
        visible: Theme.glass && root.popup
    }
    border.width: 1
    border.color: critical ? Theme.alpha(Theme.colors.error, 0.6) : Theme.hairline(popup ? 0.08 : 0.06)

    HoverHandler {
        id: hover
    }

    // Auto-hide timer for popups; paused while hovered.
    Timer {
        running: root.popup && !root.critical && !root.hovered
        interval: {
            // Apps send milliseconds; tolerate values given in seconds.
            const t = root.notification?.expireTimeout ?? -1;
            return t <= 0 ? Config.notifications.timeout : t < 100 ? t * 1000 : t;
        }
        onTriggered: root.leave(() => root.expired())
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) {
                root.leave(() => Notifications.dismiss(root.notification));
                return;
            }
            const def = root.notification?.actions?.find(a => a.identifier === "default");
            if (def)
                def.invoke();
            else if (root.popup)
                root.leave(() => root.expired());
        }
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.md

            Item {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                Layout.alignment: Qt.AlignTop

                Rectangle {
                    anchors.fill: parent
                    visible: img.status !== Image.Ready
                    radius: Theme.shape.medium
                    color: Theme.colors.surfaceContainerHighest

                    Icon {
                        anchors.centerIn: parent
                        icon: root.critical ? "warning" : "notifications"
                        size: 18
                        color: root.critical ? Theme.colors.error : Theme.colors.onSurfaceVariant
                    }
                }
                Image {
                    id: img
                    anchors.fill: parent
                    source: root.appIconSource
                    sourceSize: Qt.size(64, 64)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    visible: status === Image.Ready
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    StyledText {
                        Layout.fillWidth: true
                        text: root.notification?.summary ?? ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.weight: Font.Medium
                        color: root.critical ? Theme.colors.error : Theme.colors.onSurface
                    }
                    StyledText {
                        text: {
                            const n = root.notification;
                            if (!n)
                                return "";
                            const mins = Math.floor((Time.now.getTime() - Notifications.timeOf(n)) / 60000);
                            const age = mins < 1 ? "now" : mins < 60 ? mins + "m" : Math.floor(mins / 60) + "h";
                            return (n.appName ? n.appName + " · " : "") + age;
                        }
                        textFormat: Text.PlainText
                        font.family: Theme.font.mono
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.outline
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    // Bold/italic/links stay; images are never loaded.
                    text: U.noImages(root.notification?.body ?? "")
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: root.compact ? 2 : 5
                    font.pixelSize: Theme.font.label
                    color: Theme.colors.onSurfaceVariant
                }
            }

            IconButton {
                Layout.alignment: Qt.AlignTop
                icon: "close"
                size: Theme.size.controlSm
                iconSize: 16
                onClicked: root.leave(() => Notifications.dismiss(root.notification))
            }
        }

        // Action buttons (excluding the implicit "default" action).
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.xs
            visible: actions.count > 0

            Repeater {
                id: actions
                model: (root.notification?.actions ?? []).filter(a => a.identifier !== "default")

                Rectangle {
                    id: action

                    required property var modelData
                    required property int index
                    readonly property bool primary: index === 0

                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: Theme.shape.medium
                    color: primary ? Theme.colors.onSurface : Theme.colors.surfaceContainerHighest
                    border.width: primary ? 0 : 1
                    border.color: Theme.hairline(0.08)

                    StyledText {
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - 12)
                        text: action.modelData.text
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.pixelSize: Theme.font.label
                        font.weight: Font.Medium
                        color: action.primary ? Theme.colors.surface : Theme.colors.onSurface
                    }
                    StateLayer {
                        tint: action.primary ? Theme.colors.surface : Theme.colors.onSurface
                        onClicked: action.modelData.invoke()
                    }
                }
            }
        }
        // Inline reply (chat apps that offer it).
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            visible: root.notification?.hasInlineReply ?? false
            radius: Theme.shape.medium
            color: Theme.colors.surfaceContainerHighest
            border.width: 1
            border.color: Theme.hairline(replyInput.activeFocus ? 0.16 : 0.08)

            TextInput {
                id: replyInput
                anchors.left: parent.left
                anchors.right: send.left
                anchors.leftMargin: Theme.spacing.md
                anchors.rightMargin: Theme.spacing.sm
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.colors.onSurface
                selectionColor: Theme.alpha(Theme.colors.accent, 0.35)
                font.family: Theme.font.family
                font.pixelSize: Theme.font.label
                clip: true
                onAccepted: root.sendReply()
                Keys.onEscapePressed: focus = false

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: replyInput.text === ""
                    text: root.notification?.inlineReplyPlaceholder || I18n.t("Reply")
                    font.pixelSize: Theme.font.label
                    color: Theme.colors.outline
                }
            }
            IconButton {
                id: send
                anchors.right: parent.right
                anchors.rightMargin: 3
                anchors.verticalCenter: parent.verticalCenter
                size: Theme.size.controlSm
                iconSize: 16
                icon: "send"
                onClicked: root.sendReply()
            }
        }
    }

    function sendReply() {
        Notifications.reply(notification, replyInput.text);
        replyInput.text = "";
    }

    // Popups only: in the history list every card dripping read as noise,
    // and the panel around it has its own drips.
    DripEdge {
        seed: (root.notification?.id ?? 1) + 3
        minIntensity: "full"
        small: true
        visible: active && root.popup
    }
}

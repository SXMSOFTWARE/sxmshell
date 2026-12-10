pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import qs.components
import qs.core
import qs.integrations
import qs.themes

// The password box for anything that asks polkit for rights (pkexec,
// package managers, disk mounts, system settings). The shell registers as
// the session's polkit agent; the typed password goes straight to polkit
// through submit() and the field is emptied right after, so the shell
// never keeps it.
OverlayWindow {
    id: root

    readonly property var flow: agent.flow
    property alias password: input.text
    readonly property string notice: flow ? flow.supplementaryMessage : ""
    readonly property bool noticeIsError: flow ? flow.supplementaryIsError : false
    readonly property bool waiting: flow !== null && !flow.isResponseRequired
    readonly property string who: {
        const id = flow ? flow.selectedIdentity : null;
        return id ? (id.displayName || id.string) : "";
    }

    screen: Compositor.focusedScreen
    namespace: "sxmshell-polkit"
    open: agent.isActive
    exclusiveKeyboard: true
    scrimOpacity: 0.55
    onDismissed: cancel()

    onOpenChanged: {
        input.text = "";
        if (open)
            input.forceActiveFocus();
    }

    function submit() {
        if (!flow || !flow.isResponseRequired)
            return;
        const value = input.text;
        input.text = "";
        flow.submit(value);
    }

    function cancel() {
        input.text = "";
        if (flow)
            flow.cancelAuthenticationRequest();
    }

    PolkitAgent {
        id: agent
    }

    Connections {
        target: root.flow
        ignoreUnknownSignals: true
        function onAuthenticationFailed() {
            if (Theme.anim.enabled)
                shake.restart();
            input.forceActiveFocus();
        }
    }

    Rectangle {
        id: card

        anchors.centerIn: parent
        width: 420
        height: body.implicitHeight + Theme.spacing.xl * 2
        radius: Theme.shape.extraLarge
        color: Theme.colors.popup
        GlassRim {
            radius: parent.radius
        }
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.08)
        transform: Translate {
            id: nudge
        }

        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.97
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.medium
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.emphasizedDecel
            }
        }

        // Clicks on the card stay on the card.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: body

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.spacing.xl
            spacing: Theme.spacing.md

            Row {
                spacing: Theme.spacing.md
                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "lock"
                    size: 22
                    color: Theme.colors.onSurfaceVariant
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: I18n.t("Administrator rights needed")
                    font.weight: Font.Medium
                }
            }

            StyledText {
                width: parent.width
                text: root.flow ? root.flow.message : ""
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
            }

            StyledText {
                visible: root.who !== ""
                text: I18n.t("As %1", [root.who])
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.label
                color: Theme.colors.outline
            }

            Rectangle {
                width: parent.width
                height: 44
                radius: Theme.shape.large
                color: Theme.colors.surfaceContainer
                border.width: 1
                border.color: root.noticeIsError ? Theme.alpha(Theme.colors.error, 0.6) : input.activeFocus ? Theme.alpha(Theme.colors.onSurface, 0.18) : Theme.alpha(Theme.colors.onSurface, 0.08)

                TextInput {
                    id: input

                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.lg
                    anchors.rightMargin: 64
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "•"
                    color: Theme.colors.onSurface
                    font.family: Theme.font.mono
                    font.pixelSize: 15
                    font.letterSpacing: 2
                    enabled: !root.waiting
                    Keys.onReturnPressed: root.submit()
                    Keys.onEnterPressed: root.submit()
                    Keys.onEscapePressed: root.cancel()
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spacing.lg
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === ""
                    text: root.waiting ? I18n.t("Checking") : I18n.t("Password")
                    color: Theme.colors.outline
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.body
                }

                Keycap {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spacing.md
                    anchors.verticalCenter: parent.verticalCenter
                    keys: ["Enter"]
                    opacity: input.text === "" ? 0.5 : 1
                }
            }

            StyledText {
                width: parent.width
                visible: root.notice !== ""
                text: root.notice
                wrapMode: Text.Wrap
                font.pixelSize: Theme.font.small
                color: root.noticeIsError ? Theme.colors.error : Theme.colors.onSurfaceVariant
            }

            Item {
                width: parent.width
                height: 36

                Row {
                    anchors.right: parent.right
                    spacing: Theme.spacing.sm

                    Repeater {
                        model: [
                            { id: "cancel", label: I18n.t("Cancel"), primary: false },
                            { id: "ok", label: I18n.t("Authenticate"), primary: true }
                        ]

                        Rectangle {
                            id: button

                            required property var modelData

                            width: label.implicitWidth + Theme.spacing.lg * 2
                            height: 36
                            radius: Theme.shape.full
                            color: modelData.primary ? Theme.colors.surfaceContainerHighest : "transparent"
                            border.width: 1
                            border.color: Theme.alpha(Theme.colors.onSurface, 0.1)

                            StyledText {
                                id: label
                                anchors.centerIn: parent
                                text: button.modelData.label
                                font.pixelSize: Theme.font.label
                                color: button.modelData.primary ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
                            }

                            StateLayer {
                                onClicked: button.modelData.primary ? root.submit() : root.cancel()
                            }
                        }
                    }
                }
            }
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
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.curve
            }
        }
    }
}

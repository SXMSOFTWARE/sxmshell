import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.components.mascot
import qs.services
import qs.themes
import qs.core
import qs.modules.widgets

// One lock screen per monitor. Quiet on purpose: the time, who is logged
// in, a password line and the cat. Nothing here can unlock without PAM.
WlSessionLockSurface {
    id: surface

    required property var lock
    readonly property string statusText: lock.status
    readonly property int passwordLength: input.text.length

    // For the preview harness and tests: type and press Enter.
    function typePassword(text) {
        input.text = text;
        submit();
    }
    function submit() {
        const t = input.text;
        input.text = "";
        surface.lock.submit(t);
    }

    color: Theme.colors.surfaceContainerLowest

    Item {
        id: content

        anchors.fill: parent
        opacity: 0
        Component.onCompleted: opacity = 1

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.slow
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.curve
            }
        }

        // Top left: who and where, in the same voice as the fetch block.
        Text {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: 32
            text: Session.user + "@" + (SystemInfo.host || "localhost")
            color: Theme.colors.onSurfaceVariant
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.body
        }

        // Widgets the user put on the lock screen (Settings -> Widgets ->
        // Lock screen), in six slots around the clock. Built-in widgets
        // only: WidgetCard leaves out anything Widgets.lockAllowed refuses.
        Repeater {
            model: [
                { slot: "top-left", h: -1, v: -1 },
                { slot: "top-right", h: 1, v: -1 },
                { slot: "left", h: -1, v: 0 },
                { slot: "right", h: 1, v: 0 },
                { slot: "bottom-left", h: -1, v: 1 },
                { slot: "bottom-right", h: 1, v: 1 }
            ]

            Column {
                id: slot

                required property var modelData
                readonly property var list: Widgets.lockSlots[modelData.slot] ?? []

                x: modelData.h < 0 ? 48 : parent.width - width - 48
                y: modelData.v < 0 ? 80 : modelData.v > 0 ? parent.height - height - 80 : (parent.height - height) / 2
                spacing: Theme.spacing.lg
                visible: list.length > 0

                Repeater {
                    model: slot.list

                    WidgetCard {
                        required property var modelData
                        readonly property var size: entry?.manifest?.size ?? ({})
                        instance: modelData
                        locked: true
                        allowed: Widgets.lockAllowed(entry)
                        width: size.defaultWidth ?? 280
                        height: size.defaultHeight ?? 160
                    }
                }
            }
        }

        // Top right: battery, if any.
        Text {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 32
            visible: Power.hasBattery
            text: "bat " + Math.round(Power.percentage * 100) + "%" + (Power.charging ? " +" : "")
            color: Theme.colors.onSurfaceVariant
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.body
        }

        ColumnLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -40
            spacing: 0

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(Time.now, Config.bar.timeFormat)
                color: Theme.colors.onSurface
                font.family: Theme.font.family
                font.pixelSize: Theme.font.clock
                font.weight: Font.Normal
                font.features: ({ "tnum": 1 })
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Time.format("dddd d MMMM").toLocaleLowerCase(I18n.locale.name.replace("_", "-"))
                color: Theme.colors.onSurfaceVariant
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.title
            }

            Item {
                Layout.preferredHeight: 72
            }

            Avatar {
                Layout.alignment: Qt.AlignHCenter
                size: hasPhoto ? 72 : 56
                mood: surface.lock.failed ? "alert" : surface.lock.busy ? "curious" : "sleepy"
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Theme.spacing.sm
                text: Profile.name
                font.weight: Font.Medium
            }

            Item {
                Layout.preferredHeight: Theme.spacing.lg
            }

            // Password line: dots, never the text.
            Rectangle {
                id: field

                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 300
                implicitHeight: 44
                radius: Theme.shape.large
                transform: Translate {
                    id: nudge
                }
                color: Theme.colors.surfaceContainer
                border.width: 1
                border.color: surface.lock.failed ? Theme.alpha(Theme.colors.error, 0.6) : input.activeFocus ? Theme.alpha(Theme.colors.onSurface, 0.18) : Theme.hairline(0.08)

                Behavior on border.color {
                    ColorAnimation {
                        duration: Theme.anim.fast
                    }
                }

                TextInput {
                    id: input

                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.lg
                    anchors.rightMargin: 64
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    color: Theme.colors.onSurface
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.title
                    font.letterSpacing: 2
                    focus: true
                    enabled: !surface.lock.busy
                    Component.onCompleted: forceActiveFocus()
                    onTextChanged: if (text !== "" && surface.lock.failed)
                        surface.lock.failed = false
                    Keys.onReturnPressed: surface.submit()
                    Keys.onEnterPressed: surface.submit()
                    Keys.onEscapePressed: text = ""
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spacing.lg
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === ""
                    text: surface.lock.busy ? I18n.t("Checking") : I18n.t("Password")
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

                // A short shake on a wrong password; the only motion here.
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
                Connections {
                    target: surface.lock
                    function onAttemptsChanged() {
                        if (surface.lock.attempts > 0 && Theme.anim.enabled)
                            shake.restart();
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Theme.spacing.sm
                Layout.preferredHeight: 16
                text: surface.lock.status
                color: surface.lock.failed ? Theme.colors.error : Theme.colors.onSurfaceVariant
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.label
            }
        }

        // Bottom left: what is playing, if anything.
        Text {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: 32
            width: parent.width / 3
            visible: Media.active
            text: (Media.playing ? "playing  " : "paused  ") + Media.title + (Media.artist ? "  ·  " + Media.artist : "")
            elide: Text.ElideRight
            color: Theme.colors.outline
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.label
        }

        // Bottom right: sleep, or shut down with a second click (whoever is
        // at the keyboard should not lose the session's work by accident).
        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 24
            spacing: Theme.spacing.xs

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: confirmOff.running
                text: I18n.t("again to shut down")
                color: Theme.colors.onSurfaceVariant
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.label
            }
            IconButton {
                icon: "bedtime"
                tooltip: I18n.t("Sleep")
                onClicked: Quickshell.execDetached(Config.session.suspendCommand)
            }
            IconButton {
                icon: "power_settings_new"
                tooltip: I18n.t("Shut down")
                toggled: confirmOff.running
                onClicked: {
                    if (confirmOff.running) {
                        confirmOff.stop();
                        Session.poweroff();
                    } else {
                        confirmOff.start();
                    }
                }
            }
            Timer {
                id: confirmOff
                interval: 3000
            }
        }
    }
}

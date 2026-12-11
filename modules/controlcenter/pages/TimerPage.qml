pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services
import qs.themes
import qs.modules.controlcenter
import qs.modules.settings.parts
import qs.core

// Timer and Pomodoro: quick lengths, a typed one ("1h30", "90s", "5:00"),
// and the Pomodoro rounds. Lengths of the rounds: Settings -> Clock.
ColumnLayout {
    id: root

    spacing: Theme.spacing.sm

    PageHeader {
        Layout.fillWidth: true
        title: I18n.t("Timer")
    }

    // What runs now.
    Rectangle {
        objectName: "timerNow"
        Layout.fillWidth: true
        visible: Countdown.running
        implicitHeight: nowRow.implicitHeight + Theme.spacing.md * 2
        radius: Theme.shape.large
        color: Theme.colors.surfaceContainer

        RowLayout {
            id: nowRow
            anchors.fill: parent
            anchors.margins: Theme.spacing.md
            spacing: Theme.spacing.md

            CircularGauge {
                Layout.preferredWidth: 44
                Layout.preferredHeight: 44
                value: Countdown.progress
                thickness: 4
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    text: Countdown.label
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.headline
                    font.weight: Font.Medium
                }
                StyledText {
                    text: Countdown.mode === "pomodoro" ? (Countdown.phase === "work" ? I18n.t("Work, round %1", [Countdown.done + 1]) : Countdown.phase === "long" ? I18n.t("Long break") : I18n.t("Short break")) : I18n.t("Timer")
                    color: Theme.colors.onSurfaceVariant
                }
            }
            IconButton {
                size: Theme.size.control
                icon: Countdown.paused ? "play_arrow" : "pause"
                onClicked: Countdown.togglePause()
            }
            IconButton {
                visible: Countdown.mode === "pomodoro"
                size: Theme.size.control
                icon: "skip_next"
                onClicked: Countdown.skip()
            }
            IconButton {
                objectName: "timerStop"
                size: Theme.size.control
                icon: "stop"
                onClicked: Countdown.stop()
            }
        }
    }

    // Quick lengths.
    Flow {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        Repeater {
            model: [1, 5, 10, 15, 25, 45, 60]

            ToggleChip {
                required property int modelData
                objectName: "timerPreset"
                width: 64
                icon: "timer"
                label: modelData < 60 ? I18n.t("%1 min", [modelData]) : I18n.t("1 h")
                active: Countdown.mode === "timer" && Countdown.total === modelData * 60
                onToggled: Countdown.start(modelData * 60)
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        Field {
            id: custom
            objectName: "timerField"
            Layout.fillWidth: true
            mono: true
            placeholder: I18n.t("e.g. 20, 1h30, 90s, 5:00")
            onCommitted: t => {
                if (Countdown.startText(t))
                    custom.reset();
            }
        }
        TextButton {
            text: I18n.t("Start")
            primary: true
            onClicked: if (Countdown.startText(custom.value))
                custom.reset()
        }
    }

    ListRow {
        objectName: "pomodoroRow"
        Layout.fillWidth: true
        icon: "nest_clock_farsight_analog"
        title: I18n.t("Pomodoro")
        subtitle: I18n.t("%1 min work, %2 min break, a %3 min break every %4 rounds", [Config.timer.work, Config.timer.shortBreak, Config.timer.longBreak, Config.timer.every])
        active: Countdown.mode === "pomodoro"
        onClicked: if (Countdown.mode === "pomodoro")
            Countdown.stop()
        else
            Countdown.pomodoro()
    }
}

import QtQuick
import qs.config
import qs.core
import qs.components
import qs.components.mascot
import qs.services
import qs.themes

// Idle: the clock (and the cat, when mascot.placement is "island").
Row {
    spacing: Theme.spacing.sm

    Mascot {
        id: cat

        anchors.verticalCenter: parent.verticalCenter
        visible: Config.mascot.enabled && Config.mascot.placement === "island"
        size: 22
        mood: CatMoments.mood
        count: CatMoments.unread
        animated: CatMoments.enabled

        Connections {
            target: CatMoments
            function onBlinkNow() {
                cat.blink();
            }
        }
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Time.time
        font.pixelSize: Theme.font.title
        font.weight: Font.Medium
        font.features: ({
                "tnum": 1
            })
        color: Theme.colors.onSurface
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: 4
        radius: 2
        color: Theme.colors.accent
    }

    // A running timer: a small ring and the time left (a click pauses).
    Item {
        objectName: "islandTimer"
        visible: Countdown.running
        anchors.verticalCenter: parent.verticalCenter
        width: visible ? timerRow.implicitWidth : 0
        height: timerRow.implicitHeight

        Row {
            id: timerRow
            spacing: Theme.spacing.xs

            CircularGauge {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                value: Countdown.progress
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: (Countdown.phase === "short" || Countdown.phase === "long" ? I18n.t("break") + " " : Countdown.mode === "pomodoro" ? I18n.t("work") + " " : "") + Countdown.label + (Countdown.paused ? " ‖" : "")
                font.family: Theme.font.mono
                font.weight: Font.Medium
                color: Countdown.justFinished ? Theme.colors.accent : Theme.colors.onSurfaceVariant
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Countdown.togglePause()
        }
    }

    // During a focus session the time left stands where the date was; an
    // event running now or within the hour stands there otherwise.
    StyledText {
        objectName: "islandDate"
        visible: !Countdown.running
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 240)
        elide: Text.ElideRight
        text: Focus.active ? "focus " + Focus.label : Events.next ? (Events.next.start <= Time.now.getTime() ? I18n.t("now") : Qt.formatTime(new Date(Events.next.start), Config.bar.timeFormat.indexOf("h") >= 0 && Config.bar.timeFormat.indexOf("H") < 0 ? "h:mm AP" : "HH:mm")) + "  " + Events.next.title : Time.date
        font.family: Focus.active ? Theme.font.mono : Theme.font.family
        font.weight: Font.Medium
        font.features: ({
                "tnum": 1
            })
        color: Theme.colors.onSurfaceVariant
    }
}

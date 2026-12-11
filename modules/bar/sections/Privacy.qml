import QtQuick
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.bar

// Shown only while something records: the microphone, the camera or the
// screen, each in the accent, with who is doing it in the tooltip.
BarButton {
    id: root

    shown: Privacy.active || Recorder.recording
    horizontalPadding: Theme.spacing.sm
    spacing: 4
    tooltip: Recorder.recording ? I18n.t("Recording the screen: click to stop") : Privacy.summary

    // While the shell records the screen, a click stops it.
    onClicked: Recorder.recording ? Recorder.stop() : ShellState.toggleControlCenter("audio")

    Row {
        objectName: "recordingDot"
        anchors.verticalCenter: parent.verticalCenter
        visible: Recorder.recording
        spacing: 4
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: Theme.colors.accent
            SequentialAnimation on opacity {
                running: Recorder.recording && Theme.anim.running
                loops: Animation.Infinite
                NumberAnimation {
                    to: 0.35
                    duration: 700
                }
                NumberAnimation {
                    to: 1
                    duration: 700
                }
            }
        }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Recorder.time
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.small
            color: Theme.colors.onSurface
        }
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        visible: Privacy.mic.length > 0
        icon: "mic"
        size: 16
        color: Theme.colors.accent
    }
    Icon {
        anchors.verticalCenter: parent.verticalCenter
        visible: Privacy.camera.length > 0
        icon: "videocam"
        size: 16
        color: Theme.colors.accent
    }
    Icon {
        anchors.verticalCenter: parent.verticalCenter
        visible: Privacy.screen
        icon: "screen_share"
        size: 16
        color: Theme.colors.accent
    }
}

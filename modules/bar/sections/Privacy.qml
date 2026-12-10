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

    shown: Privacy.active
    horizontalPadding: Theme.spacing.sm
    spacing: 4
    tooltip: Privacy.summary

    onClicked: ShellState.toggleControlCenter("audio")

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

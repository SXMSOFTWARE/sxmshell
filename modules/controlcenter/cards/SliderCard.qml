import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.themes

// Output volume, microphone and screen brightness.
Card {
    implicitHeight: col.implicitHeight + Theme.spacing.md * 2
    level: 0

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.xs
            StyledSlider {
                Layout.fillWidth: true
                icon: Audio.icon
                iconClickable: true
                enabled: Audio.ready
                value: Audio.volume
                to: 1
                onMoved: Audio.setVolume(value)
                onIconClicked: Audio.toggleMute()
            }
            IconButton {
                icon: "chevron_right"
                size: 32
                tooltip: "Output devices"
                onClicked: ShellState.controlCenterPage = "audio"
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.xs
            visible: Audio.source !== null
            StyledSlider {
                Layout.fillWidth: true
                icon: Audio.micMuted ? "mic_off" : "mic"
                iconClickable: true
                value: Audio.micVolume
                to: 1
                onMoved: Audio.setMicVolume(value)
                onIconClicked: Audio.toggleMicMute()
            }
            IconButton {
                icon: "chevron_right"
                size: 32
                tooltip: "Input devices"
                onClicked: ShellState.controlCenterPage = "audio"
            }
        }

        StyledSlider {
            Layout.fillWidth: true
            Layout.rightMargin: 36
            visible: Brightness.available
            icon: "brightness_6"
            value: Brightness.value
            onMoved: Brightness.set(value)
            Component.onCompleted: Brightness.refresh()
        }
    }
}

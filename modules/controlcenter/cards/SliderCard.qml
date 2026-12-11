import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.themes

// Output volume, microphone and brightness. Every row has the same icon,
// track, value and chevron columns, so the tracks line up.
ColumnLayout {
    spacing: Theme.spacing.xs

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.xs
        StyledSlider {
            Layout.fillWidth: true
            icon: Audio.icon
            iconClickable: true
            enabled: Audio.ready
            muted: Audio.muted
            value: Audio.volume
            to: 1
            onMoved: Audio.setVolume(value)
            onIconClicked: Audio.toggleMute()
        }
        IconButton {
            icon: "chevron_right"
            size: Theme.size.controlSm
            iconSize: 18
            tooltip: I18n.t("Output devices")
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
            muted: Audio.micMuted
            value: Audio.micVolume
            to: 1
            onMoved: Audio.setMicVolume(value)
            onIconClicked: Audio.toggleMicMute()
        }
        IconButton {
            icon: "chevron_right"
            size: Theme.size.controlSm
            iconSize: 18
            tooltip: I18n.t("Input devices")
            onClicked: ShellState.controlCenterPage = "audio"
        }
    }

    StyledSlider {
        Layout.fillWidth: true
        Layout.rightMargin: 28 + Theme.spacing.xs
        visible: Brightness.available
        icon: "brightness_6"
        value: Brightness.value
        onMoved: Brightness.set(value)
        Component.onCompleted: Brightness.refresh()
    }
}

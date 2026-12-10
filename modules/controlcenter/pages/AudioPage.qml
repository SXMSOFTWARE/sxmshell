pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.themes
import qs.modules.controlcenter
import qs.core

ColumnLayout {
    spacing: Theme.spacing.sm

    PageHeader {
        Layout.fillWidth: true
        title: I18n.t("Sound")
    }

    StyledText {
        text: I18n.t("Output")
        font.weight: Font.Medium
        color: Theme.colors.primary
    }

    StyledSlider {
        Layout.fillWidth: true
        icon: Audio.icon
        iconClickable: true
        value: Audio.volume
        onMoved: Audio.setVolume(value)
        onIconClicked: Audio.toggleMute()
    }

    Repeater {
        model: Audio.sinks

        ListRow {
            required property var modelData
            Layout.fillWidth: true
            icon: "speaker"
            title: Audio.nodeName(modelData)
            active: Audio.sink === modelData
            onClicked: Audio.setDefaultSink(modelData)
        }
    }

    StyledText {
        Layout.topMargin: Theme.spacing.sm
        text: I18n.t("Input")
        font.weight: Font.Medium
        color: Theme.colors.primary
    }

    StyledSlider {
        Layout.fillWidth: true
        visible: Audio.source !== null
        icon: Audio.micMuted ? "mic_off" : "mic"
        iconClickable: true
        value: Audio.micVolume
        onMoved: Audio.setMicVolume(value)
        onIconClicked: Audio.toggleMicMute()
    }

    Repeater {
        model: Audio.sources

        ListRow {
            required property var modelData
            Layout.fillWidth: true
            icon: "mic"
            title: Audio.nodeName(modelData)
            active: Audio.source === modelData
            onClicked: Audio.setDefaultSource(modelData)
        }
    }
}

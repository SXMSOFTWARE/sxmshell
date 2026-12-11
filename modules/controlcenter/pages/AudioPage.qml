pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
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

    // Per-app volume, only while something plays.
    StyledText {
        Layout.topMargin: Theme.spacing.sm
        visible: Audio.streams.length > 0
        text: I18n.t("Apps")
        font.weight: Font.Medium
        color: Theme.colors.primary
    }

    // Stream volume can only be read and set on bound nodes.
    PwObjectTracker {
        objects: Audio.streams
    }

    Repeater {
        model: Audio.streams

        RowLayout {
            id: stream
            required property var modelData
            objectName: "mixer:" + Audio.streamName(modelData)
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            AppIcon {
                Layout.preferredWidth: Theme.size.iconLg
                Layout.preferredHeight: Theme.size.iconLg
                source: Quickshell.iconPath(Audio.streamIcon(stream.modelData), true)
                name: Audio.streamName(stream.modelData)
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: Audio.streamName(stream.modelData) + ((stream.modelData.properties ?? {})["media.name"] ? " · " + stream.modelData.properties["media.name"] : "")
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.onSurfaceVariant
                    elide: Text.ElideRight
                }
                StyledSlider {
                    Layout.fillWidth: true
                    icon: stream.modelData.audio.muted ? "volume_off" : "volume_up"
                    iconClickable: true
                    muted: stream.modelData.audio.muted
                    value: stream.modelData.audio.volume
                    onMoved: Audio.setStreamVolume(stream.modelData, value)
                    onIconClicked: Audio.toggleStreamMute(stream.modelData)
                }
            }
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
